# Account email template. Use dict set headers to override from_addr or mime_type.
dict set headers subject [lang::message::lookup $locale [dict get $values subject_msg_key] "" $values 0 0]
set body [lang::message::lookup $locale [dict get $values body_msg_key] "" $values 0 0]

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
