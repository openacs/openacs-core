ad_include_contract {
    Show information of a user as a form

    @param user_id        show user of this user_id. Use current user, if no user_id is provided
    @param return_url     return to this URL when DONE.
    @param edit_p         show form in edit mode, when set to true
    @param show_groups_p  does currently nothing
    @param message        passed as a hidden form field. No idea why.
} {
    {user_id:naturalnum ""}
    {return_url:localurl ""}
    {edit_p:boolean false}    
    {show_groups_p:boolean false}
    {message:optional}
}

auth::require_login -account_status closed

if { $user_id eq "" } {
    set user_id [ad_conn untrusted_user_id]
} elseif { $user_id != [auth::get_user_id -account_status closed] } {
    permission::require_permission -object_id $user_id -privilege admin
}

if { $return_url eq "" } {
    set return_url [ad_conn url]
}

set action_url "[subsite::get_element -element url]user/basic-info-update"

acs_user::get -user_id $user_id -array user

set authority_name [auth::authority::get_element -authority_id $user(authority_id) -element pretty_name]

set form_elms { authority_id username first_names last_name email screen_name url bio }
foreach elm $form_elms {
    set elm_mode($elm) {}
}
set read_only_elements [auth::sync::get_sync_elements -authority_id $user(authority_id)]
set read_only_notice_p [expr {[llength $read_only_elements] > 0}]
if { ![acs_user::site_wide_admin_p] } {
    lappend read_only_elements authority_id username
}
foreach elm $read_only_elements {
    set elm_mode($elm) {display}
}

set edit_mode_p [expr {[form::get_action user_info] ne ""}]

set form_mode display
if { $edit_p } {
    set form_mode edit
}

ad_form -name user_info -cancel_url $return_url -action $action_url -mode $form_mode -form {
    {user_id:integer(hidden),optional}
    {return_url:text(hidden),optional}
    {message:text(hidden),optional}
}

# Fill the form elements list
set elms_list [list]

if { [llength [auth::authority::get_authority_options]] > 1 } {
    lappend elms_list {
        authority_id:text(select)
        {mode $elm_mode(authority_id)}
        {label "[_ acs-subsite.Authority]"}
        {options {[auth::authority::get_authority_options]}}
    }
} else {
    lappend read_only_elements authority_id
}

if { $user(authority_id) != [auth::authority::local]
     || ![auth::UseEmailForLoginP]
     || ([acs_user::site_wide_admin_p] && [llength [auth::authority::get_authority_options]] > 1)
 } {
    lappend elms_list {
        username:text(text)
        {label "[_ acs-subsite.Username]"}
        {mode $elm_mode(username)}
    }
} else {
    lappend read_only_elements username
}

# TODO: Use get_registration_form_elements, or auto-generate the form somehow? Deferred.

lappend elms_list {
    first_names:text
    {label "[_ acs-subsite.First_names]"}
    {html {size 50}}
    {mode $elm_mode(first_names)}
} {
    last_name:text
    {label "[_ acs-subsite.Last_name]"}
    {html {size 50}}
    {mode $elm_mode(last_name)}
} {
    email:text(email)
    {label "[_ acs-subsite.Email]"}
    {html {size 50}}
    {mode $elm_mode(email)}
}

set screen_name_display_mode [acs_user::ScreenName]
if {  $screen_name_display_mode ne "none" } {
    lappend elms_list [list screen_name:text[expr {$screen_name_display_mode eq "solicit" ? ",optional" : ""}] \
                           {label "[_ acs-subsite.Screen_name]"} \
                           {html {size 50}} \
                           {mode $elm_mode(screen_name)} \
                          ]
}

lappend elms_list {
    url:text(url),optional
    {label "[_ acs-subsite.Home_page]"}
    {html {size 50}}
    {mode $elm_mode(url)}
} {
    bio:text(textarea),optional
    {label "[_ acs-subsite.Biography]"}
    {html {rows 8 cols 60}}
    {mode $elm_mode(bio)}
    {display_value {[ad_text_to_html -- $user(bio)]}}
}

set locale_options [list]
db_foreach get_locales {} {
    if { [lang::message::message_exists_p -varname label $locale acs-lang.this-language] } {
        #set label "[lang::message::lookup $locale acs-lang.this-language]"
    }
    lappend locale_options [list ${label} $locale]
}

if { [llength $locale_options] > 1 } {
    lappend elms_list {
        site_wide_locale:text(select_locales),optional
        {label "[_ acs-lang.Your_Preferred_Locale]"}
        {options $locale_options}
    }
}

lappend elms_list [list \
                       timezone:text(select),optional \
                       {label "[_ acs-lang.Your_timezone]"} \
                       [list options [db_list_of_lists get_timezones {}]]]

# Setting focus on the first editable element of the form
set first_element {}
foreach elm $form_elms {
    if { $elm_mode($elm) eq "" && ( [lsearch $read_only_elements $elm] eq -1) } {
        set first_element $elm
        break
    }
}
set focus "user_info.$first_element"

#
ad_form -extend -name user_info -form $elms_list -on_request {
    foreach var { authority_id first_names last_name email username screen_name url bio } {
        set $var $user($var)
    }

    set site_wide_locale [ad_conn locale]

    set timezone [lang::user::timezone]
    if { $timezone eq "" } {
        set timezone [lang::system::timezone]
    }

} -on_submit {

    set user_info(authority_id) $user(authority_id)
    set user_info(username) $user(username)
    foreach elm $form_elms {
        if { $elm_mode($elm) eq "" && [info exists $elm] } {
            set user_info($elm) [string trim [set $elm]]
        }
    }

    set pending_email ""
    set admin_email_change_p 0
    if {[info exists user_info(email)]} {
        if {![string equal -nocase $user_info(email) $user(email)]} {
            set admin_email_change_p [expr {
                [acs_user::site_wide_admin_p]
                && $user_id != [ad_conn user_id]
                && "email" ni $read_only_elements
            }]
            if {!$admin_email_change_p} {
                set pending_email $user_info(email)
            }
        }
        if {!$admin_email_change_p} {
            unset user_info(email)
        }
    }

    db_transaction {
        if {$admin_email_change_p} {
            # Serialize with pending-change requests and confirmations.
            db_string admin_email_change_lock_party {
                select email from parties where party_id = :user_id for update
            }
        }
        set account_info [auth::update_local_account \
                        -authority_id $user(authority_id) \
                        -username $user(username) \
                        -array user_info]
        if {$admin_email_change_p && [dict get $account_info update_status] eq "ok"} {
            if {[dict get $account_info user_id] != $user_id} {
                error "Account changed during administrator email update"
            }
            db_dml admin_email_change_clear_pending {
                delete from subsite_email_changes where user_id = :user_id
            }
        }
    }

    # Handle authentication problems
    switch -- [dict get $account_info update_status] {
        ok {
            if {$pending_email ne ""} {
                if {[catch {
                    subsite::request_email_change $user_id $user(email) $pending_email
                }]} {
                    form set_error user_info email [_ acs-subsite.Email_change_request_failed]
                    break
                }
                util_user_message -message [_ acs-subsite.Email_change_pending]
            }
            # Updating locale/tz data
            if { [info exists site_wide_locale] } {
                lang::user::set_locale $site_wide_locale
            }
            lang::user::set_timezone $timezone
        }
        default {
            # Adding the error to the first element, but only if there are no element messages
            if { [llength [dict get $account_info element_messages]] == 0 } {
                form set_error user_info $first_element [dict get $account_info update_message]
            }

            # Element messages
            foreach { elm_name elm_error } [dict get $account_info element_messages] {
                form set_error user_info $elm_name $elm_error
            }
            break
        }
    }

} -after_submit {
    if {[ad_conn account_status] eq "closed"} {
        auth::verify_account_status
    }

    ad_returnredirect $return_url
    ad_script_abort
}

# LARS HACK: Make the URL and email elements real links
if { ![form is_valid user_info] } {
    element set_properties user_info email \
        -display_value "<a href=\"mailto:[element get_value user_info email]\">[element get_value user_info email]</a>"

    set url [element get_value user_info url]
    if {   ![string match -nocase "http://*" $url]
        && ![string match -nocase "https://*" $url]
    } {
        element set_properties user_info url \
            -display_value "<a href=\"http://$url\">$url</a>"
    } else {
        element set_properties user_info url -display_value \
            "<a href=\"$url\">$url</a>"
    }
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
