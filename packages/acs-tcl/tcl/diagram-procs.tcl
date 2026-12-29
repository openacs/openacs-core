ad_library {
    Shared rendering and filesystem caching of trusted DOT and D2 diagrams.
}

namespace eval ::util::diagram {}

ad_proc -private ::util::diagram::_digest {value} {
    Compute the SHA-256 digest used for diagram cache and lock identities.

    @param value Value to hash
    @return SHA-256 hexadecimal digest
} {
    return [ns_crypto::md string -digest sha256 -- $value]
}

ad_proc -private ::util::diagram::_directory {directory} {
    Resolve the private diagram cache directory.

    @param directory Explicit directory, or empty for the server default
    @return Normalized absolute directory path
} {
    if {$directory eq ""} {
        set directory [file join [ad_tmpdir] oacs-diagrams [ns_info server]]
    }
    return [file normalize $directory]
}

ad_proc -private ::util::diagram::_run {command timeout} {
    Run a renderer with bounded diagnostics and a runtime limit.
    A pipeline permits terminating and reaping the child on timeout.
    Standard error is merged into the diagnostic output.

    @param command Renderer command as a Tcl list
    @param timeout Maximum runtime in seconds
    @return Captured renderer diagnostics
} {
    # Use a pipe instead of exec so a timeout can terminate and reap the renderer.
    # Merge stderr into bounded diagnostics; successful warnings are not errors.
    set channel [open [list | {*}$command 2>@1] r]
    set children [pid $channel]
    set output ""
    set finished 0
    try {
        fconfigure $channel -blocking 0 -encoding utf-8 -translation auto
        set deadline [expr {[clock milliseconds] + 1000 * $timeout}]
        while {1} {
            set chunk [read $channel 65536]
            if {[string length $output] < 65536} {
                append output [string range $chunk 0 [expr {65535 - [string length $output]}]]
            }
            if {[eof $channel]} {
                break
            }
            if {[clock milliseconds] >= $deadline} {
                return -code error -errorcode {UTIL DIAGRAM TIMEOUT} \
                    "diagram renderer exceeded its ${timeout}s time limit"
            }
            ns_sleep 10ms
        }
        # Nonblocking close does not report a pipeline's exit status.
        fconfigure $channel -blocking 1
        set finished 1
        set pipe $channel
        set channel ""
        if {[catch {
            close $pipe
        } message options]} {
            return -options $options "diagram renderer failed: $message\n$output"
        }
        return $output
    } finally {
        if {!$finished} {
            foreach child $children {
                catch {
                    ns_kill -nocomplain $child 9
                }
            }
        }
        if {$channel ne ""} {
            catch {
                fconfigure $channel -blocking 1
            }
            catch {
                close $channel
            }
        }
    }
}

ad_proc -private ::util::diagram::_version {engine binary timeout} {
    Read and cache a renderer version, invalidating it when its executable changes.

    @param engine Renderer name
    @param binary Absolute executable path
    @param timeout Version-query runtime limit in seconds
    @return Renderer version string
} {
    file stat $binary stat
    set identity [list $engine $binary $stat(mtime) $stat(ctime) $stat(size) $stat(ino)]
    set lock [acs::disk_cache_mutex [list diagram-version $identity]]
    ns_mutex lock $lock
    try {
        if {![nsv_get util_diagram_versions $identity version]} {
            set flag [expr {$engine eq "dot" ? "-V" : "--version"}]
            set version [string trim [_run [list $binary $flag] $timeout]]
            if {$version eq ""} {
                error "diagram renderer returned no version"
            }
            nsv_set util_diagram_versions $identity $version
        }
    } finally {
        ns_mutex unlock $lock
    }
    return $version
}

ad_proc -private ::util::diagram::_read {path} {
    Read a UTF-8 diagram artifact, closing its channel on success or failure.

    @param path Artifact filename
    @return File contents
} {
    set channel [open $path r]
    try {
        fconfigure $channel -encoding utf-8 -translation auto
        return [read $channel]
    } finally {
        close $channel
    }
}

ad_proc -private ::util::diagram::_fragment {svg} {
    Extract the complete SVG root after skipping XML declarations, comments
    and doctypes. This does not sanitize SVG content.

    @param svg Trusted renderer output
    @return SVG root element and its contents
} {
    # Preserve the complete SVG root, without assumptions about prologue line counts.
    set svg [string trimleft $svg "\ufeff \t\r\n"]
    # Native Graphviz and D2 emit declarations/comments before the root. Skip
    # those spans rather than mistaking '<svg' inside a comment for the root.
    while {1} {
        if {[string range $svg 0 1] eq "<?"} {
            set end [string first ?> $svg]
            if {$end < 0} {
                error "incomplete SVG processing instruction"
            }
            incr end
        } elseif {[string range $svg 0 3] eq "<!--"} {
            set end [string first --> $svg]
            if {$end < 0} {
                error "incomplete SVG comment"
            }
            incr end 2
        } elseif {[string range $svg 0 8] eq "<!DOCTYPE"} {
            set quote ""
            set depth 0
            set end -1
            for {set i 9} {$i < [string length $svg]} {incr i} {
                set char [string index $svg $i]
                if {$quote ne ""} {
                    if {$char eq $quote} {
                        set quote ""
                    }
                } else {
                    switch -- $char {
                        {"} -
                        {'} {
                            set quote $char
                        }
                        {[} { 
                            incr depth
                        }
                        {]} {
                            incr depth -1
                        }
                        {>} {
                            if {$depth == 0} {
                                set end $i
                                break
                            }
                        }
                    }
                }
            }
            if {$end < 0} {
                error "incomplete SVG doctype"
            }
        } else {
            break
        }
        set svg [string trimleft [string range $svg [expr {$end + 1}] end]]
    }
    if {![regexp -indices {^<svg(?:[[:space:]]|>)} $svg first]} {
        error "diagram renderer did not produce an SVG root"
    }
    set end [string last </svg> $svg]
    if {$end < [lindex $first 0]} {
        error "diagram renderer produced incomplete SVG"
    }
    return [string range $svg [lindex $first 0] [expr {$end + 5}]]
}

ad_proc -private ::util::diagram::_generate {engine binary flags timeout max_svg_bytes source} {
    Render SVG on a disk-cache miss, removing temporary input and output files.

    @param engine Renderer name
    @param binary Renderer executable
    @param flags Renderer command options
    @param timeout Maximum runtime in seconds
    @param max_svg_bytes Maximum generated file size
    @param source Trusted diagram source
    @return Validated SVG content
} {
    set channel [file tempfile input [file join [ad_tmpdir] .diagram-]]
    set output $input.svg
    try {
        fconfigure $channel -encoding utf-8 -translation lf
        puts -nonewline $channel $source
        close $channel
        set channel ""
        if {$engine eq "dot"} {
            set command [list $binary {*}$flags -o $output $input]
        } else {
            set command [list $binary {*}$flags -- $input $output]
        }
        _run $command $timeout
        if {![file isfile $output] || [file size $output] > $max_svg_bytes} {
            error "diagram renderer produced no SVG within its size limit"
        }
        set svg [_read $output]
        _fragment $svg
        return $svg
    } finally {
        if {$channel ne ""} {
            close $channel
        }
        file delete -force -- $input $output
    }
}

ad_proc -public ::util::diagram::render {
    {-engine dot}
    {-layout ""}
    {-theme:integer 0}
    {-binary ""}
    {-cache_dir ""}
    {-timeout:integer 10}
    {-max_source_bytes:integer 1048576}
    {-max_svg_bytes:integer 10485760}
    source
} {
    Render trusted DOT or D2 source into a filesystem-cached SVG artifact.
    No Markdown or xotcl-core dependency is required. Errors are propagated.
    Renderers are optional external executables, resolved with util::which or
    selected explicitly with -binary. The command is run without a shell.

    @param engine dot or d2
    @param layout Graphviz engine (default dot), or D2 layout (default dagre)
    @param theme D2 theme ID; must be 0 for DOT
    @param binary Optional absolute renderer path
    @param cache_dir Private writable cache directory; defaults to a server-specific
           directory below ad_tmpdir
    @param timeout Maximum renderer/version-query runtime in seconds (1..300)
    @param max_source_bytes Maximum source size in UTF-8 bytes
    @param max_svg_bytes Maximum generated SVG size, checked before publication
    @return Dict containing path, svg, key, engine, version and mime_type. When
            DiskCache is disabled, path is empty and svg contains the result. The caller
            must not modify the cached file. Cache identity includes source,
            renderer path/version and rendering options, but not inline CSS.
    @see util::inline_svg_from_diagram
    @see util::diagram::cache_cleanup
} {
    if {$engine ni {dot d2}} {
        error "diagram engine must be dot or d2"
    }
    if {$timeout < 1 || $timeout > 300} {
        error "diagram timeout must be 1..300 seconds"
    }
    if {$max_source_bytes < 1 || $max_svg_bytes < 1} {
        error "diagram size limits must be positive"
    }
    if {[string length [encoding convertto utf-8 $source]] > $max_source_bytes} {
        error "diagram source exceeds its size limit"
    }
    if {$layout eq ""} {
        set layout [expr {$engine eq "dot" ? "dot" : "dagre"}]
    }
    if {$engine eq "dot"} {
        if {$layout ni {dot neato fdp sfdp circo twopi osage patchwork} || $theme != 0} {
            error "invalid DOT layout or nonzero DOT theme"
        }
        set flags [list -K$layout -Tsvg]
    } else {
        if {$layout ni {dagre elk tala} || $theme < 0} {
            error "invalid D2 layout or theme"
        }
        set flags [list --layout=$layout --theme=$theme --timeout=$timeout \
                       --allow-local-files=false --allow-private-network=false]
    }
    if {$binary eq ""} {
        set binary [::util::which $engine]
    }
    if {$binary eq "" || ![file isfile $binary] || ![file executable $binary]} {
        error "diagram renderer '$engine' is unavailable"
    }
    set binary [file normalize $binary]
    set version [_version $engine $binary $timeout]
    set directory [_directory $cache_dir]
    set key [_digest [list svg-v2 $engine $binary $version $flags $source]]
    set call [list ::util::diagram::_generate $engine $binary $flags $timeout $max_svg_bytes $source]
    set svg [acs::disk_cache_eval -key diagrams -id $key -cache_dir $directory \
                 -file_var path -call $call]
    if {[string length [encoding convertto utf-8 $svg]] > $max_svg_bytes} {
        error "cached SVG exceeds its size limit"
    }
    return [dict create path $path svg $svg key $key engine $engine version $version mime_type image/svg+xml]
}

ad_proc -public ::util::inline_svg_from_diagram {
    {-engine dot}
    {-css ""}
    {-layout ""}
    {-theme:integer 0}
    {-binary ""}
    {-cache_dir ""}
    {-timeout:integer 10}
    source
} {
    Embed a cached DOT/D2 SVG, preserving links and the historical div.inner
    wrapper. Source and CSS must be trusted; this is not an SVG sanitizer.
    The SVG root and links are retained; XML declarations, doctypes and leading
    comments are excluded from the inline fragment. Errors are propagated.
    SVG IDs and embedded styles are not rewritten; callers embedding multiple
    diagrams must take possible ID/style collisions into account.

    @param engine dot or d2
    @param css Optional trusted CSS emitted before the wrapper, not cached
    @param layout Renderer layout engine
    @param theme D2 theme ID
    @param binary Optional renderer path
    @param cache_dir Optional private cache directory
    @param timeout Renderer runtime limit in seconds
    @return Inline SVG HTML
    @see util::diagram::render
    @see util::inline_svg_from_dot
} {
    set artifact [::util::diagram::render -engine $engine -layout $layout -theme $theme \
                      -binary $binary -cache_dir $cache_dir -timeout $timeout -- $source]
    set svg [::util::diagram::_fragment [dict get $artifact svg]]
    set result ""
    if {$css ne ""} {
        append result <style>$css</style>
    }
    append result "<div class='inner'>$svg</div>"
    return $result
}

ad_proc -public ::util::diagram::cache_cleanup {
    {-cache_dir ""}
    {-max_age:integer 604800}
} {
    Remove cached SVGs not used for max_age seconds. Usage is recorded in a
    .used sidecar so cache hits do not change the SVG's Last-Modified time.
    Cleanup takes the disk cache partition mutex for each artifact. It can be
    scheduled by the application; no background job is installed automatically.
    Private cache directories must not be shared with untrusted writers. Old
    temporary files left by a crashed process can be removed during maintenance.

    @param cache_dir Same cache directory used by render
    @param max_age Maximum idle age in seconds; 0 removes all existing artifacts
    @return Number of removed SVG artifacts
} {
    if {$max_age < 0} {
        error "diagram cache age must be nonnegative"
    }
    set directory [_directory $cache_dir]
    set cutoff [expr {[clock seconds] - $max_age}]
    set count 0
    foreach path [glob -nocomplain -directory $directory *-*] {
        if {![regexp {^([0-9a-f]{64})-[0-9a-fA-F]{40}$} [file tail $path] match id]} {
            continue
        }
        set lock [acs::disk_cache_mutex $id]
        ns_mutex lock $lock
        try {
            if {![file isfile $path]} {
                continue
            }
            set used [expr {[file isfile $path.used] ? "$path.used" : $path}]
            if {[file mtime $used] <= $cutoff} {
                file delete -force -- $path $path.used
                incr count
            }
        } finally {
            ns_mutex unlock $lock
        }
    }
    return $count
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
