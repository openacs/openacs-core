ad_library {

    Test procs in defined in tcl/json-procs.tcl

}

aa_register_case \
    -cats {api smoke} \
    -procs {
        util::json2dict
    } \
    json_to_dict {

        Test JSON to dict conversions

    } {
        set json {{"results":[{"name":"bootstrap-icons","latest":"https://cdnjs.cloudflare.com/ajax/libs/bootstrap-icons/1.11.3/bootstrap-icons.svg","filename":"bootstrap-icons.svg","description":"Official open source SVG icon library for Bootstrap","version":"1.11.3"}],"total":1,"available":3}}
        set jsonDict [util::json2dict $json]
        aa_equals cdnjs-API $jsonDict {results {{name bootstrap-icons latest https://cdnjs.cloudflare.com/ajax/libs/bootstrap-icons/1.11.3/bootstrap-icons.svg filename bootstrap-icons.svg description {Official open source SVG icon library for Bootstrap} version 1.11.3}} total 1 available 3}

        set json {{
            "Verlag": "De Gruyter",
            "Auflage": {"nr": 1, "jahr": 2020 },
            "Autor": [
                      {"Vorname": "Hans Robert", "Familienname": "Hansen"},
                      {"Vorname": "Jan ", "Familienname": "Mendling"},
                      {"Vorname": "Gustaf", "Familienname": "Neumann"} ],
            "Schlagworte": ["Wirtschaftsinformatik", "Einführung"]
        }}
        set jsonDict [util::json2dict $json]
        aa_equals with-object-container $jsonDict {Verlag {De Gruyter} Auflage {nr 1 jahr 2020} Autor {{Vorname {Hans Robert} Familienname Hansen} {Vorname {Jan } Familienname Mendling} {Vorname Gustaf Familienname Neumann}} Schlagworte {Wirtschaftsinformatik Einführung}}


        set json {{
            "Titel": "Wirtschaftsinformatik",
            "Schlagworte": [["hello","world"], "Einführung"]
        }}
        set jsonDict [util::json2dict $json]
        aa_equals with-array-container $jsonDict {Titel Wirtschaftsinformatik Schlagworte {{hello world} Einführung}}

        set json {{
            "Titel": "Wirtschaftsinformatik",
            "nested": {"a":1, "b":{"o1":1,"o2":2}, "objectcontainer": {"o3":3,"o4":4}},
            "objectcontainer": {"a":"b","c":"d"}
        }}
        set jsonDict [util::json2dict $json]
        aa_equals literal-objectcontainer $jsonDict {Titel Wirtschaftsinformatik nested {a 1 b {o1 1 o2 2} objectcontainer {o3 3 o4 4}} objectcontainer {a b c d}}

        set json {{
            "Titel": "Wirtschaftsinformatik",
            "nested": {"a":1, "b":{"o1":1,"o2":2}, "objectcontainer": {"o3":3,"o4":4}},
            "arraycontainer":  ["a", [1,2,3], "c"]
        }}
        set jsonDict [util::json2dict $json]
        aa_equals literal-arraycontainer $jsonDict {Titel Wirtschaftsinformatik nested {a 1 b {o1 1 o2 2} objectcontainer {o3 3 o4 4}} arraycontainer {a {1 2 3} c}}

        set json {{"text":"prefix\"suffix","null":null,"empty":"","literal":"null","boolean":false,"number":1e+03}}
        set jsonDict [util::json2dict $json]
        aa_equals escaped-quote [dict get $jsonDict text] {prefix"suffix}
        aa_equals null-value [dict get $jsonDict null] null
        aa_equals empty-string [dict get $jsonDict empty] ""
        aa_equals literal-null [dict get $jsonDict literal] null
        aa_equals boolean [dict get $jsonDict boolean] false
        aa_equals numeric-spelling [dict get $jsonDict number] 1e+03
        aa_equals top-level-array [util::json2dict {[null,"",false]}] {null {} false}
        aa_equals top-level-scalar [util::json2dict {-12}] -12
        aa_true malformed-input {[catch {util::json2dict {[1,]}}]}
    }


aa_register_case \
    -cats {api smoke} \
    -procs {util::json::gen} \
    legacy_json_generation {
        Test the compatibility generator used by SCORM.
    } {
        set values [list records [util::json::array::create [list \
            [util::json::object::create {name Example count 1 valid true missing null text {}}]]] \
            empty [util::json::array::create {}]]
        set legacy [util::json::object::create $values]
        set output [util::json::gen $legacy]
        aa_true bad-wrapper-length {[catch {util::json::gen _object_}]}

        if {[::acs::icanuse "ns_json"]} {
            aa_equals nested-legacy-values [util::json2dict $output] \
                {records {{name Example count 1 valid true missing null text {}}} empty {}}
            set key {quoted"key}
            set text "prefix\"suffix\\path\r\n\t"
            set output [util::json::gen [util::json::object::create [list $key $text]]]
            aa_equals escaped-key-and-value [dict get [util::json2dict $output] $key] $text
            aa_equals invalid-number-is-string \
                [ns_json parse -output triples -- [util::json::gen [util::json::array::create {001 NaN}]]] \
                {{} array {0 string 001 1 string NaN}}
        } else {
            aa_equals legacy-fallback $output [util::json::gen_inner $legacy]
        }
    }
