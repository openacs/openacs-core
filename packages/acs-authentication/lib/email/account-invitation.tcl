# Account email template. Use dict set headers to override from_addr or mime_type.
set system_name [dict get $values system_name]
set reset_url [dict get $values reset_url]
dict set headers subject "$system_name: Set up your account"
set body "An account has been created for you at $system_name. To set your password, open this link within 30 minutes:

$reset_url

The link can be used once."

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
