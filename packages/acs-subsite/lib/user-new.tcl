ad_include_contract {
    ADP include for adding new users

    Expects parameters:

    @param self_register_p Is the form for users who self register (1) or
                           for administrators who create oher users (0)?

    @param admin_invitation_p Use the admin invitation flow. Suppresses local
                              password email and passes only the user ID to next_url,
                              even while verification or approval is pending.

    @param suppress_password_email_p Skip automatic password mail from the
                                     local registration driver.

    @param authority_id Explicit registration authority for an administrator
                        creating a user. An empty value uses the site default.

    @param next_url        Any url to redirect to after the form has been
                           submitted.  The variables user_id,
                           and account_message may be added to the URL. Optional.

    @param email           Prepopulate the register form with given email.
                           Optional.

    @param return_url      URL to redirect to after creation, will not get any
                           query vars added

    @param rel_group_id    The name of a group which you want to relate this
                           user to after creating the user.  Will add
                           an element to the form where the user can
                           pick a relation among the permissible
                           rel-types for the group. Can be empty.

} {
    {self_register_p:boolean 1}
    {admin_invitation_p:boolean 0}
    {authority_id:naturalnum ""}
    {suppress_password_email_p:boolean 0}
    {next_url ""}
    {email ""}
    {return_url ""}
    {rel_group_id:integer ""}
}

if {$self_register_p} {
    set authority_id ""
    auth::self_registration
}

# Redirect to HTTPS if so configured
if { [security::RestrictLoginToSSLP] } {
    security::require_secure_conn
}

# Let the browser apply the logout cookies before rendering a form.
# The request processor may already have generated a session-bound CSRF
# token, whereas the next request will use an anonymous token.
if {$self_register_p
    && ([ad_conn user_id] != 0 || [ad_conn untrusted_user_id] != 0)} {
    ad_user_logout
    ad_returnredirect [export_vars -base [ns_conn url] -no_empty {email return_url}]
    ad_script_abort
}

# Public registration and callers using the default authority can use the
# configured assessment. Explicit administrator choices use the account form.
if {$authority_id eq ""} {
    set implName [parameter::get -parameter "RegistrationImplName" -package_id [subsite::main_site_id]]
    set callback_url [callback -catch -impl "$implName" user::registration]
    if {$callback_url ne ""} {
        ad_returnredirect [export_vars -base $callback_url {return_url}]
        ad_script_abort
    }
}

# Pre-generate user_id for double-click protection
set user_id [db_nextval acs_object_id_seq]

set register_exports {next_url user_id return_url}
if {$authority_id ne ""} {
    lappend register_exports authority_id
}
ad_form -name register \
    -export $register_exports \
    -form [auth::get_registration_form_elements -authority_id $authority_id] \
    -csrf_protection_p true

#
# Standard validator
#
# If the data is not submitted via a POST request, bail out hard. The
# request might come from an hacking attempt.
set validate {
    {email
        {[party::get_by_email -email $email] eq ""}
        "[_ acs-subsite.Email_already_exists]"
    }
    {email
        {[require_post]}
        "Only POST requests are allowed"
    }
}

#
# Handling of additional groups
#
if { $rel_group_id ne "" } {
    ad_form -extend -name register -form {
        {rel_group_id:integer(hidden),optional}
    }

    if { [permission::permission_p -object_id $rel_group_id -privilege "admin"] } {
        ad_form -extend -name register -form {
            {rel_type:text(select)
                {label "Role"}
                {options {[group::get_rel_types_options -group_id $rel_group_id]}}
            }
        }
    } else {
        ad_form -extend -name register -form {
            {rel_type:text(hidden)
                {value "membership_rel"}
            }
        }
    }
}

#
# Register the validators after all form-fields were added (in case
# conditional fields were added needing validators).
#
ad_form -extend -name register -validate $validate

ad_form -extend -name register -on_request {
    # Populate elements from local variables

} -on_submit {
    
    db_transaction {
        array set creation_info [auth::create_user \
                                     -user_id $user_id \
                                     -authority_id $authority_id \
                                     -verify_password_confirm \
                                     -self_register=$self_register_p \
                                     -suppress_password_email=[expr {$admin_invitation_p || $suppress_password_email_p}] \
                                     -username $username \
                                     -email $email \
                                     -first_names $first_names \
                                     -last_name $last_name \
                                     -screen_name $screen_name \
                                     -password $password \
                                     -password_confirm $password_confirm \
                                     -url $url \
                                     -secret_question $secret_question \
                                     -secret_answer $secret_answer]

        if { $creation_info(creation_status) eq "ok" && $rel_group_id ne "" } {
            group::add_member \
                -group_id $rel_group_id \
                -user_id $user_id \
                -rel_type $rel_type
        }
    }

    # Handle registration problems

    switch -- $creation_info(creation_status) {
        ok {
            # Continue below
        }
        default {
            # Adding the error to the first element, but only if there are no element messages
            if { [llength $creation_info(element_messages)] == 0 } {
                array set reg_elms [auth::get_registration_elements -authority_id $authority_id]
                set first_elm [lindex [concat $reg_elms(required) $reg_elms(optional)] 0]
                form set_error register $first_elm $creation_info(creation_message)
            }

            # Element messages
            foreach { elm_name elm_error } $creation_info(element_messages) {
                form set_error register $elm_name $elm_error
            }
            break
        }
    }

    # The invitation lets a recipient set a password. Account verification
    # and approval still control whether the new account can sign in.
    if {$admin_invitation_p && !$self_register_p && $next_url ne ""} {
        ad_returnredirect [export_vars -base $next_url {user_id}]
        ad_script_abort
    }

    switch -- $creation_info(account_status) {
        ok {
            # Continue below
        }
        default {
            set subsite_id [ad_conn subsite_id]

            if {[parameter::get -package_id $subsite_id -parameter RegistrationRequiresEmailVerificationP -default 0] &&
                $creation_info(account_status) eq "closed"} {
                    ad_return_warning "Email Validation is required" $creation_info(account_message)
                    ad_script_abort
            }
            if {[parameter::get -package_id $subsite_id -parameter RegistrationRequiresApprovalP -default 0] &&
                $creation_info(account_status) eq "closed"} {
                    ad_return_warning "Account approval is required" $creation_info(account_message)
                    ad_script_abort
            }

            # Display the message on a separate page
            ad_returnredirect \
                -message $creation_info(account_message) \
                -html \
                "[subsite::get_element -element url]register/account-closed"
            ad_script_abort
        }
    }

} -after_submit {

    if { $next_url ne "" } {
        # Pass the password through the client property for the next page.
        security::set_client_property_password $password
        ad_returnredirect [export_vars -base $next_url {
            user_id {account_message $creation_info(account_message)}
        }]
        ad_script_abort
    }


    # User is registered and logged in
    if { $return_url eq "" } {
        # Redirect to subsite home page.
        set return_url [subsite::get_element -element url]
    }

    # If the user is self registering, then try to set the preferred
    # locale (assuming the user has set it as an anonymous visitor
    # before registering).
    if { $self_register_p } {
        # We need to explicitly get the cookie and not use
        # lang::user::locale, as we are now a registered user,
        # but one without a valid locale setting.
        set locale [ad_get_cookie "ad_locale"]
        if { $locale ne "" } {
            lang::user::set_locale $locale
            ad_set_cookie -replace t -max_age 0 "ad_locale" ""
        }
    }

    # Handle account_message
    if { $creation_info(account_message) ne "" && $self_register_p } {
        # Only do this if user is self-registering
        # as opposed to creating an account for someone else
        ad_returnredirect [export_vars -base "[subsite::get_element -element url]register/account-message" {
            { message $creation_info(account_message) } return_url
        }]
        ad_script_abort
    } else {
        # No messages
        ad_returnredirect $return_url
        ad_script_abort
    }
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
