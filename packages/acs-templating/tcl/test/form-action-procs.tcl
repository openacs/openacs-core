ad_library {Regression tests for browser-facing default form actions.}

aa_register_case -cats {api smoke production_safe} -bugs {3132} -procs {
    template::form::render
} template_form_vhost_action {
    Render form tags with isolated connection state for a host-node mapped request.
} {
    set child [interp create]
    try {
        interp alias $child ad_urlencode_folder_path {} ad_urlencode_folder_path
        interp eval $child {
            namespace eval template::form {}
            namespace eval template::widget {}
            proc ad_library args {}
            proc ad_proc args {
                if {[lindex $args 1] eq "template::form::render"} {
                    lassign $args visibility name arguments documentation body
                    proc ::$name $arguments $body
                }
            }
            proc template::form::get_reference {} {
                uplevel 1 {
                    set level 0
                    set elements {}
                    array set properties {method post mode edit}
                    array set form_properties {mode edit edit_buttons {}}
                    if {$::explicit_action ne ""} {
                        set properties(action) $::explicit_action
                    }
                }
            }
            proc template::widget::merge_tag_attributes {name attributes} {return $attributes}
            proc ad_conn key {dict get {url {/mapped/team/edit form} vhost_url {/team/edit form}} $key}
            proc ns_conn key {dict get {url /raw-request-path} $key}
            proc export_vars args {return ""}
        }

        interp eval $child [list source [file join [acs_package_root_dir acs-templating] tcl form-procs.tcl]]
        set default_form [interp eval $child {
            set explicit_action ""
            template::form::render example {}
        }]
        aa_true "A default POST form action uses the encoded browser-facing path"             [string match {*method="post"*action="/team/edit%20form"*} $default_form]

        set explicit_form [interp eval $child {
            set explicit_action /different-action
            template::form::render example {}
        }]
        aa_true "An explicit form action is preserved"             [string match {*action="/different-action"*} $explicit_form]
    } finally {
        interp delete $child
    }
}
