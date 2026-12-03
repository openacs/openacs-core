# Account email template. Use dict set headers to override from_addr or mime_type.
set system_name [dict get $values system_name]
set username [dict get $values username]
set label [lang::message::lookup $locale acs-subsite.change_password_email_subject "" $values 0 0]
dict set headers subject "$system_name: $label $username"
set intro [lang::message::lookup $locale acs-subsite.change_password_email_body_0 "" $values 0 0]
set closing [lang::message::lookup $locale acs-subsite.change_password_email_body_1 "" $values 0 0]
set body "$intro\n\n[dict get $values reset_url]\n\n$closing"

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
