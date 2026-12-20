ad_library {
    Regression coverage for dynamic attributes during package creation (#3397).
}

aa_register_case -cats {api smoke production_safe} -procs {
    apm::package_version::attributes::get_spec
    apm::package_version::attributes::default_value
} apm_package_add_attributes {
    Check creation form defaults, escaping, submitted values, and validation
    without registering packages or writing specification files.
} {
    set blocks {}
    foreach {filename start_marker end_marker} {
        package-add.tcl {set version_attribute_fields ""} {set form_name "packageAdd"}
        package-add-2.tcl {dict for {attribute_name attribute}} {db_transaction}
    } {
        set channel [open [file join [acs_package_root_dir acs-admin] www apm $filename]]
        try {set source [read $channel]} finally {close $channel}
        set start [string first $start_marker $source]
        set end [string first $end_marker $source $start]
        if {$start < 0 || $end < 0} {error "Missing attribute handling in $filename"}
        lappend blocks [string range $source $start $end-1]
    }
    lassign $blocks render collect
    set child [interp create]
    try {
        interp eval $child {
            namespace eval apm::package_version::attributes {}
            proc ns_queryexists {name} {dict exists $::submitted $name}
            proc ns_queryget {name} {dict get $::submitted $name}
            proc ad_return_complaint {count message} {set ::complaint $message}
            proc ad_script_abort {} {error TEST_ABORT}
        }
        foreach command {
            apm::package_version::attributes::get_spec
            apm::package_version::attributes::default_value
            apm::package_version::attributes::validate_maturity
            ns_quotehtml
        } {
            interp alias $child $command {} $command
        }
        interp eval $child $render
        set html [interp eval $child {set version_attribute_fields}]
        dict for {name spec} [apm::package_version::attributes::get_spec] {
            set default [apm::package_version::attributes::default_value $name]
            aa_true "Creation form includes $name with its specification default" \
                {[string first "name=\"$name\"" $html] >= 0
                 && [string first "value=\"[ns_quotehtml $default]\"" $html] >= 0}
        }
        interp eval $child {set submitted {}}
        interp eval $child $collect
        dict for {name spec} [apm::package_version::attributes::get_spec] {
            aa_equals "Missing $name uses its default" \
                [interp eval $child [list set attributes($name)]] \
                [apm::package_version::attributes::default_value $name]
        }
        set values [list maturity 3 license {Example "License"} license_url https://example.invalid/license \
                        package_instance_name {A & B} install {news forums}]
        interp eval $child [list set submitted $values]
        interp eval $child $collect
        dict for {name value} $values {
            aa_equals "Submitted $name preserved" [interp eval $child [list set attributes($name)]] $value
        }
        foreach maturity {bogus -2 5} {
            interp eval $child [list set submitted [list maturity $maturity]]
            set code [catch {interp eval $child $collect} message]
            aa_equals "Invalid maturity $maturity aborts" $code 1
            aa_equals "Invalid maturity $maturity stops processing" $message TEST_ABORT
            aa_true "Invalid maturity $maturity gives a complaint" \
                {[interp eval $child {set complaint}] ne ""}
        }
        foreach maturity {-1 0 4 {}} {
            interp eval $child [list set submitted [list maturity $maturity]]
            aa_equals "Valid maturity '$maturity' accepted" [catch {interp eval $child $collect}] 0
        }
        # Extend the specification to check generic rendering and attribute isolation.
        set spec [apm::package_version::attributes::get_spec]
        dict set spec custom [list pretty_name {Custom <label>} default_value {"<&}]
        interp alias $child apm::package_version::attributes::get_spec {}
        interp eval $child [list proc apm::package_version::attributes::get_spec {} [list return $spec]]
        interp eval $child [list proc apm::package_version::attributes::default_value {name} {
            set spec [apm::package_version::attributes::get_spec]
            if {[dict exists $spec $name default_value]} {return [dict get $spec $name default_value]}
            return ""
        }]
        interp eval $child $render
        set html [interp eval $child {set version_attribute_fields}]
        aa_true "Attribute label is escaped" {[string first {Custom &lt;label&gt;} $html] >= 0}
        aa_true "Attribute default is escaped" {[string first [ns_quotehtml {"<&}] $html] >= 0}
        interp eval $child {set submitted {maturity 2 custom not-an-integer}}
        aa_equals "Validator does not leak to subsequent attributes" [catch {interp eval $child $collect}] 0
        aa_equals "Additional specification attribute is collected" \
            [interp eval $child {set attributes(custom)}] not-an-integer
    } finally {
        interp delete $child
    }
}
