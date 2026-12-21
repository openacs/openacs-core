ad_page_contract {
    Flush login attempts

    @author Günter Ernst (guenter.ernst@wu.ac.at)
    @creation-date 2018-02-19
    @cvs-id $Id$
} {
    {attempt_key:token,multiple {}}
    {single_attempt_key:token ""}
}

acs_admin::security::require_post



if {$single_attempt_key ne ""} {
    set attempt_key [list $single_attempt_key]
}
if {$attempt_key eq "all"} {
    ::auth::login_attempts::reset_all
} else {
    foreach k $attempt_key {
        ::auth::login_attempts::reset -login_attempt_key $k
    }
}

ad_returnredirect "login-attempts"
ad_script_abort

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
