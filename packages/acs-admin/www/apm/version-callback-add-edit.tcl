ad_page_contract {
    Page for editing and adding callbacks. If type is provided we are in edit
    mode.

    @author Peter Marklund
    @creation-date 28 January 2003
    @cvs-id $Id$
} {
    version_id:naturalnum,notnull
    {type ""}
}

acs_admin::security::protect_form callback


db_1row package_version_info {
    select pretty_name, version_name
    from apm_package_version_info
    where version_id = :version_id
}

set return_url [export_vars -base version-callbacks { version_id }]

# Set default values for type and proc name
if { $type eq "" } {
    # We are in add mode
    set edit_mode_p 0
    set unused_types [apm_unused_callback_types -version_id $version_id]
    set type_options [list]
    foreach unused_type $unused_types {
        lappend type_options [list $unused_type $unused_type]
    }
    set type_value [lindex $type_options 0]
    set proc_value ""
    set page_title "Add Tcl Callback"
} else {
    # We are in edit mode
    set edit_mode_p 1
    set type_options [list [list $type $type]]
    set type_value $type
    set proc_value [apm_get_callback_proc -type $type -version_id $version_id]
    set page_title "Edit Tcl Callback"
}

set context [list \
                 [list "." "Package Manager"] \
                 [list [export_vars -base version-view { version_id }] "$pretty_name $version_name"] \
                 [list $return_url "Tcl Callbacks"] \
                 $page_title]

set type_label "Tcl procedure name"
ad_form -csrf_protection_p true -name callback -cancel_url $return_url -form {
    {version_id:integer(hidden)
      {value $version_id}
    }

    {return_url:text(hidden)
      {value $return_url}
    }

    {edit_mode_p:text(hidden)
      {value $edit_mode_p}
    }

    {type:text(select)
      {label "Type"}
      {options {$type_options}}
      {value $type_value}
    }

    {proc:text
      {label $type_label}
      {html {size 40 maxlength 300}}
      {value $proc_value}
    }

} -validate {
    {proc
        { {namespace which ::$proc} ne "" }
        {The specified procedure name does not exist. Is the -procs.tcl file loaded?}
    }
    {proc
        { [apm_callback_has_valid_args -type $type -proc_name $proc] }
        {The callback proc $proc must be defined with ad_proc [expr {[apm_arg_names_for_callback_type -type $type] eq "" ?
                                                                     "and should take no arguments" :
                                                                     "and have the following required switches: [apm_arg_names_for_callback_type -type $type]"}]}
    }
} -on_submit {

    apm_set_callback_proc -type $type -version_id $version_id $proc

    apm_package_install_spec $version_id

    ad_returnredirect $return_url
    ad_script_abort
}

if { $edit_mode_p } {
    element set_properties callback type -mode display
}

ad_return_template

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
