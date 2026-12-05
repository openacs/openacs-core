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
