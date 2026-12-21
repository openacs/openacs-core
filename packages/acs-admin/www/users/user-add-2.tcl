ad_page_contract {
    Processes a new user created by an admin
    @cvs-id $Id$
} -query {
    user_id:naturalnum,notnull
    {referer:localurl "/acs-admin/users"}
}

security::csrf::new

set user [acs_user::get -user_id $user_id]
if {![dict exists $user authority_id]} {
    ns_returnnotfound
    ad_script_abort
}

set first_names [dict get $user first_names]
set last_name [dict get $user last_name]
set email [dict get $user email]
set invitation_available_p [expr {$email ne ""
    && [dict get $user authority_id] eq [auth::authority::local]}]
set context [list [list "./" "Users"] "Invite added user"]
set export_vars [export_vars -form {user_id referer}]

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
