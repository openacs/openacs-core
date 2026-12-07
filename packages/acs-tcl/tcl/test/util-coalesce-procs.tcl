ad_library {
    Regression tests for util::coalesce.
}

aa_register_case -cats {api smoke production_safe} -procs {util::coalesce} \
    util_coalesce_values {
        Select the first nonempty value without trimming or boolean coercion.
    } {
        foreach {label values expected} {
            {no arguments} {} {}
            {one empty value} {{}} {}
            {all empty} {{} {} {}} {}
            {first value} {first second} first
            {skip empty values} {{} {} selected later} selected
            {zero is a value} {{} 0 later} 0
            {false is a value} {{} false later} false
            {whitespace is a value} {{} { } later} { }
            {option-like value} {{} -option later} -option
            {list value} {{} {one two} later} {one two}
            {literal Tcl syntax} {{} {$x; [error untouched]} later} {$x; [error untouched]}
        } {
            aa_equals $label [util::coalesce {*}$values] $expected
        }
        set bytes [binary decode hex 00017f80ff]
        aa_equals "Binary value preserved" \
            [binary encode hex [util::coalesce "" $bytes later]] \
            [binary encode hex $bytes]
        aa_equals "Unicode value preserved" [util::coalesce "" "Grüße 世界" later] "Grüße 世界"
    }
