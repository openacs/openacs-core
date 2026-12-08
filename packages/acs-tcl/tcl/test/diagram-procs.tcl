ad_library {
    Regression tests for common SVG rendering, caching and the DOT wrapper.
}
namespace eval ::util::diagram::test {}

ad_proc -private ::util::diagram::test::fixture {directory name} {
    Create an executable shell fixture for renderer cache and failure tests.

    @param directory Temporary fixture directory
    @param name Fixture name selecting normal, failure, invalid or slow behavior
    @return Executable fixture path
} {
    set path [file join $directory $name]
    set channel [open $path w]
    puts $channel {#!/bin/sh
case "$1" in -V|--version) echo fixture-renderer-v1; exit 0;; esac
while [ "$#" -gt 0 ]; do
    case "$1" in
        -o) output="$2"; shift 2;;
        --) output="$2"; break;;
        *) shift;;
    esac
done
printf 'render\n' >> "${0%/*}/count"
case "${0##*/}" in
    slow) while :; do :; done;;
    failure) printf '<svg>partial' > "$output"; exit 1;;
    invalid) printf 'not svg' > "$output"; exit 0;;
esac
printf '<?xml version="1.0"?>\n<!-- renderer -->\n<svg xmlns="http://www.w3.org/2000/svg"><a href="show-object?object=test"><text>OK</text></a></svg>' > "$output"
}
    close $channel
    file attributes $path -permissions 0700
    return $path
}

ad_proc -private ::util::diagram::test::renders {directory} {
    Count renderer invocations recorded by the shell fixture.

    @param directory Temporary fixture directory
    @return Number of recorded rendering invocations
} {
    if {![file exists $directory/count]} {
        return 0
    }
    return [llength [split [string trim [::util::diagram::_read $directory/count]] \n]]
}

ad_proc -private ::util::diagram::test::artifacts {directory} {
    List generated disk-cache artifacts, excluding usage records.

    @param directory Diagram cache directory
    @return List of artifact paths
} {
    set result {}
    foreach path [glob -nocomplain -directory $directory *] {
        if {[regexp {^[0-9a-f]{64}-[0-9a-fA-F]{40}$} [file tail $path]]} {
            lappend result $path
        }
    }
    return $result
}

aa_register_case -cats {api} -procs {
    util::diagram::render util::diagram::cache_cleanup util::inline_svg_from_diagram
    util::inline_svg_from_dot
} diagram_cache {
    Cache identity, publication, cleanup, process failures and legacy markup.
} {
    if {$::tcl_platform(platform) ne "unix"} {
        aa_log "Skipping shell-fixture diagram tests on this platform"
        return
    }
    set svg [::util::diagram::_fragment {<?xml version="1.0"?>
<!-- title contains <svg> -->
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg xmlns="http://www.w3.org/2000/svg"><text>OK</text></svg>}]
    aa_equals "Preamble comments cannot masquerade as an SVG root" \
        [ns_quotehtml $svg] \
        [ns_quotehtml {<svg xmlns="http://www.w3.org/2000/svg"><text>OK</text></svg>}]
    set directory [ad_mktmpdir]
    set cache [file join $directory cache]
    try {
        # render normalizes executable paths before caching their version.
        set binary [file normalize [::util::diagram::test::fixture $directory ok]]
        set first [util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}]
        set second [util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}]
        aa_equals "Repeated source has one cache artifact" \
            [ns_quotehtml $first] [ns_quotehtml $second]
        aa_equals "Cache hit does not run renderer" [::util::diagram::test::renders $directory] 1
        set changed [util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> c}}]
        aa_true "Changed source has a different identity" {[dict get $changed key] ne [dict get $first key]}
        set layout [util::diagram::render -binary $binary -layout neato -cache_dir $cache {digraph {a -> b}}]
        aa_true "Layout participates in cache identity" {[dict get $layout key] ne [dict get $first key]}
        set version [::util::diagram::_version dot $binary 10]
        file stat $binary stat
        nsv_set util_diagram_versions [list dot $binary $stat(mtime) $stat(ctime) $stat(size) $stat(ino)] different-version
        set updated [util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}]
        aa_true "Version participates in cache identity" {[dict get $updated key] ne [dict get $first key]}
        set html [util::inline_svg_from_diagram -binary $binary -cache_dir $cache -css {svg {width:100%}} {digraph {a -> b}}]
        aa_true "Historical wrapper and SVG links are retained" \
            [string match {<style>*</style><div class='inner'><svg*<a href=*</svg></div>} $html]
        aa_true "XML declaration and pre-root comments are removed" \
            [expr {[string first {<?xml} $html] < 0 && [string first {<!-- renderer -->} $html] < 0}]
        set touched [dict get $updated path]
        set modified [file mtime $touched]
        file mtime $touched.used 1
        util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}
        aa_true "Cache hit refreshes usage without rewriting SVG" \
            {[file mtime $touched.used] > 1 && [file mtime $touched] == $modified}
        file mtime [dict get $changed path].used 1
        aa_equals "Idle cleanup removes old artifact only" \
            [util::diagram::cache_cleanup -cache_dir $cache -max_age 60] 1
        aa_true "Recently used artifact survives cleanup" {[file exists $touched]}
        foreach mode {failure invalid} {
            set failing [::util::diagram::test::fixture $directory $mode]
            set before [llength [::util::diagram::test::artifacts $cache]]
            aa_true "$mode renderer fails" [catch {
                util::diagram::render -binary $failing -cache_dir $cache {digraph {a -> b}}
            }]
            aa_equals "$mode does not publish an artifact" \
                [llength [::util::diagram::test::artifacts $cache]] $before
            aa_equals "$mode leaves no temporary files" \
                [glob -nocomplain -directory $cache .diagram-*] {}
        }
        set slow [::util::diagram::test::fixture $directory slow]
        set start [clock milliseconds]
        set failed [catch {
            util::diagram::render -binary $slow -timeout 1 -cache_dir $cache {digraph {a -> b}}
        } message options]
        aa_true "Timeout is reported with a stable error code" \
            {$failed && [dict get $options -errorcode] eq {UTIL DIAGRAM TIMEOUT}}
        aa_true "Timed-out renderer is reaped promptly" {[clock milliseconds] - $start < 3000}
        aa_equals "Timeout leaves no temporary files" [glob -nocomplain -directory $cache .diagram-*] {}
        aa_true "Source limit is enforced before running a renderer" [catch {
            util::diagram::render -binary $binary -max_source_bytes 1 -cache_dir $cache xx
        }]
        aa_true "Cached output also respects a stricter size limit" [catch {
            util::diagram::render -binary $binary -max_svg_bytes 1 -cache_dir $cache {digraph {a -> b}}
        }]
        aa_equals "Legacy wrapper returns empty on failure" [util::inline_svg_from_dot {not valid DOT}] {}
    } finally {
        file delete -force -- $directory
    }
}

aa_register_case -cats {api} -procs {util::diagram::render} diagram_cache_concurrent {
    Concurrent misses for one key invoke the renderer once.
} {
    if {$::tcl_platform(platform) ne "unix"} {
        return
    }
    set directory [ad_mktmpdir]
    set threads {}
    try {
        set binary [::util::diagram::test::fixture $directory ok]
        set options [list -binary $binary -cache_dir [file join $directory cache]]
        for {set i 0} {$i < 6} {incr i} {
            lappend threads [ns_thread create [list apply {{options} {
                util::diagram::render {*}$options -- {digraph {a -> b}}
            }} $options]]
        }
        set keys {}
        foreach thread $threads {
            lappend keys [dict get [ns_thread wait $thread] key]
        }
        set threads {}
        aa_equals "Concurrent calls share one cache key" [llength [lsort -unique $keys]] 1
        aa_equals "Concurrent misses execute renderer only once" [::util::diagram::test::renders $directory] 1
    } finally {
        foreach thread $threads {
            catch {
                ns_thread wait $thread
            }
        }
        file delete -force -- $directory
    }
}

aa_register_case -cats {api} -procs {util::diagram::render} diagram_native_renderers {
    Optional native Graphviz/D2 smoke tests, including inline links.
} {
    set directory [ad_mktmpdir]
    try {
        foreach {engine source} {
            dot {digraph {
                a [URL="show-object?object=a"]
                a -> b
            }}
            d2 {a: {
                link: "show-object?object=a"
            }
            a -> b}
        } {
            if {[util::which $engine] eq ""} {
                aa_log "Skipping unavailable $engine renderer"
                continue
            }
            set artifact [util::diagram::render -engine $engine -cache_dir $directory $source]
            set svg [::util::diagram::_fragment [dict get $artifact svg]]
            aa_true "$engine creates SVG" {[string match {<svg*</svg>} $svg]}
            aa_true "$engine preserves class links" {[string first {show-object?object=a} $svg] >= 0}
        }
    } finally {
        file delete -force -- $directory
    }
}

aa_register_case -cats {api} -procs {util::diagram::render acs::disk_cache_eval} diagram_cache_disabled {
    Disabled disk caching returns usable SVG without a persistent artifact.
} {
    if {$::tcl_platform(platform) ne "unix"} {
        return
    }
    set directory [ad_mktmpdir]
    try {
        aa_stub parameter::get_from_package_key {return 0}
        set binary [::util::diagram::test::fixture $directory ok]
        set cache [file join $directory cache]
        set first [util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}]
        util::diagram::render -binary $binary -cache_dir $cache {digraph {a -> b}}
        aa_equals "Disabled cache has no file path" [dict get $first path] ""
        aa_true "Disabled cache returns SVG" {[string first {<svg} [dict get $first svg]] >= 0}
        aa_equals "Disabled cache renders each call" [::util::diagram::test::renders $directory] 2
        aa_true "Disabled cache creates no cache directory" {![file exists $cache]}
    } finally {
        file delete -force -- $directory
    }
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
