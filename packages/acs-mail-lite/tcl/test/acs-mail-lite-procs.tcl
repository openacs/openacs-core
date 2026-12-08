ad_library {

    Tests for procs in tcl/acs-mail-lite-procs.tcl

}

aa_register_case \
    -cats {api smoke} \
    -procs {
        acs_mail_lite::send
    } \
    email_send {
        Test acs_mail_lite::send
    } {
        # Select a deterministic transport without altering the site's SMTP
        # configuration. Keep MIME construction and message bookkeeping real.
        aa_stub acs_mail_lite::get_delivery_parameters {
            return {SMTPHost fixture.invalid SMTPPort 25 SMTPTimeout 1
                SMTPUser {} SMTPPassword {} EmailDeliveryMode smtp}
        }
        aa_stub smtp::sendmessage {
            set headers {}
            foreach {option value} $args {
                if {$option eq "-header"} {lappend headers $value}
            }
            lappend ::email_send_transport_calls [dict create \
                headers $headers \
                subject [mime::field_decode [lindex [mime::getheader $part Subject] 0]] \
                message [mime::buildmessage $part]]
            return {}
        }
        set ::email_send_transport_calls {}
        # Uncommitted queue rows cannot be picked up by the real mail sweeper.
        aa_run_with_teardown -rollback -test_code {

            set package_id [apm_package_id_from_key "acs-mail-lite"]
            set orig_send_immediately_p [parameter::get \
                                             -package_id $package_id \
                                             -parameter "send_immediately" \
                                             -default 0]
            parameter::set_value \
                -package_id $package_id \
                -parameter "send_immediately" \
                -value 0

            set any_object_id [db_string get_any_object {
                select max(object_id) from acs_objects
            }]

            set sender_info [acs::test::user::create]
            set recipient_info [acs::test::user::create]
            set from_addr [dict get $sender_info email]
            set to_addr [dict get $recipient_info email]


            set ::email_send_transport_calls {}
            aa_section "Scheduled sending"

            set subject {Test scheduled subject}
            set body {Test scheduled body}

            acs_mail_lite::send \
                -to_addr $to_addr \
                -from_addr $from_addr \
                -subject $subject \
                -body $body \
                -object_id $any_object_id

            aa_true "Mail was scheduled for sending" [db_0or1row check_scheduled {
                select 1 from acs_mail_lite_queue
                where object_id = :any_object_id
                and to_addr = :to_addr
                and from_addr = :from_addr
                and subject = :subject
                and body = :body
            }]

            aa_equals "Scheduled mail does not invoke the transport" \
                [llength $::email_send_transport_calls] 0

            set subject {Test immediate subject}
            set body {Test immediate body}

            aa_section "Immediate sending"
            acs_mail_lite::send \
                -to_addr $to_addr \
                -from_addr $from_addr \
                -subject $subject \
                -body $body \
                -object_id $any_object_id \
                -send_immediately

            aa_equals "Immediate send invokes the transport once" \
                [llength $::email_send_transport_calls] 1
            set sent [lindex $::email_send_transport_calls 0]
            set to_header [lsearch -inline -index 0 [dict get $sent headers] To]
            aa_equals "Transport receives the intended recipient" [lindex $to_header 1] $to_addr
            aa_equals "Transport receives the decoded MIME subject" \
                [dict get $sent subject] $subject
            aa_true "Transport receives the MIME body" \
                [expr {[string first $body [dict get $sent message]] >= 0}]

            set recipient_id [dict get $recipient_info user_id]
            aa_false "Mail was NOT scheduled for sending" [db_0or1row check_scheduled {
                select 1 from acs_mail_lite_queue
                where object_id = :any_object_id
                and to_addr = :to_addr
                and from_addr = :from_addr
                and subject = :subject
                and body = :body
            }]
            aa_true "A unique id was assigned to the message" [db_0or1row check_id {
                select 1 from acs_mail_lite_send_msg_id_map
                where object_id = :any_object_id
                and package_id = :package_id
                and party_id = :recipient_id
            }]

        } -teardown_code {

            # Database fixtures are rolled back; restore the cached parameter
            # and discard captured messages even if setup or an assertion fails.
            if {[info exists orig_send_immediately_p]} {
                parameter::set_value \
                    -package_id $package_id \
                    -parameter "send_immediately" \
                    -value $orig_send_immediately_p
            }
            unset -nocomplain ::email_send_transport_calls
        }
    }

#
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
