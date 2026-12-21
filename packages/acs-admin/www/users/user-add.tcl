ad_page_contract {
    Adding a user by an administrator

    @cvs-id $Id$
} -query {
    {referer "/acs-admin/users"}
    {authority_id:naturalnum ""}
} -properties {
    context:onevalue
    export_vars:onevalue
}

acs_admin::security::protect_form register

set context [list [list "." "Users"] "Add user"]

set next_url user-add-2

if {$authority_id eq ""} {
    set authority_id [auth::authority::local]
}

template::multirow create registration_authorities id label selected_p
set eligible_p 0
foreach option [auth::authority::get_authority_options] {
    lassign $option label id
    if {[auth::authority::get_element -authority_id $id -element register_impl_id] eq ""} {
        continue
    }
    set selected_p [expr {$id eq $authority_id}]
    template::multirow append registration_authorities $id $label $selected_p
    if {$selected_p} {
        set eligible_p 1
    }
}

if {!$eligible_p} {
    ad_return_complaint 1 "Choose an enabled authentication authority with a registration driver."
    ad_script_abort
}

if {[template::multirow size registration_authorities] > 1} {
    template::add_event_listener -id registration-authority -event change -preventdefault=false \
        -script {this.form.requestSubmit();}
}

set subsite_id [ad_conn subsite_id]
set user_new_template [parameter::get -parameter "UserNewTemplate" -package_id $subsite_id]

if {$user_new_template eq ""} {
    set user_new_template "/packages/acs-subsite/lib/user-new"
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
