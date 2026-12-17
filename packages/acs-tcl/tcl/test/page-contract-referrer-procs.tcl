ad_library {
    HTTP regression tests for complaint-page referrer handling.
}

aa_register_case -cats {api smoke} -bugs {3487} -procs {
    ad_page_contract ad_parse_template util::get_referrer
} page_contract_complaint_referrer {
    Complaint return links use the trusted referrer computed by ad_page_contract,
    independently of a missing, empty, or conflicting page-level prev_url.
} {
    set files {}
    set requests {}
    set base [string trimright [acs::test::url] /]
    set referrer "$base/__aa_complaint_referrer_[ns_rand 1000000000]"
    set unrelated /__aa_unrelated_page_variable
    try {
        foreach {scenario prefix} {
            absent {}
            empty {set prev_url ""}
            conflicting {set prev_url /__aa_unrelated_page_variable}
        } {
            set channel [ad_opentmpfile temporary .tcl]
            lappend files $temporary
            try {
                puts $channel $prefix
                puts $channel {
                    ns_set put [ns_conn outputheaders] X-AA-Trusted-Referrer [util::get_referrer -trusted]
                    ad_page_contract {Complaint referrer regression} {
                        required_integer:integer
                    }
                    ns_return 200 text/plain "valid integer: $required_integer"
                }
            } finally {
                close $channel
            }
            set tail [file tail $temporary]
            set fixture [file join [acs_root_dir] www $tail]
            file rename -- $temporary $fixture
            lappend files $fixture
            dict set requests $scenario /$tail
        }
        foreach {scenario fixture referer expected} [list \
            absent absent $referrer [list $referrer] \
            empty empty $referrer [list $referrer] \
            conflicting conflicting $referrer [list $referrer] \
            no_referrer absent "" {} \
            external_referrer absent https://outside.example/ {}] {
            set headers [list Accept text/html]
            if {$referer ne ""} {lappend headers Referer $referer}
            set response [acs::test::http -headers $headers [dict get $requests $fixture]]
            aa_equals "$scenario: validation response status" [dict get $response status] 422
            set trusted [ns_set iget [dict get $response headers] X-AA-Trusted-Referrer]
            aa_equals "$scenario: trusted referrer was computed" $trusted \
                [expr {$scenario in {no_referrer external_referrer} ? "" : $referrer}]
            set html [dict get $response body]
            aa_true "$scenario: complaint rendered" [string match *required_integer* $html]
            set document [dom parse -html -- $html]
            try {
                set links {}
                foreach anchor [$document selectNodes {//a[@href]}] {
                    set href [$anchor getAttribute href]
                    if {$href in [list $referrer $unrelated https://outside.example/]} {lappend links $href}
                }
                # Assertion values are rendered in HTML by the test UI.
                aa_equals "$scenario: complaint return link uses the trusted referrer" \
                    [ns_quotehtml $links] [ns_quotehtml $expected]
            } finally {
                $document delete
            }
        }
        set response [acs::test::http "[dict get $requests absent]?required_integer=42"]
        aa_equals "Valid input: normal response status" [dict get $response status] 200
        aa_equals "Valid input: page completes" [dict get $response body] {valid integer: 42}
    } finally {
        foreach file $files {file delete -force -- $file}
    }
}
