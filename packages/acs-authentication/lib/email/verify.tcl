# Account email template. Use dict set headers to override from_addr or mime_type.
dict set headers subject [lang::message::lookup $locale acs-subsite.lt_Welcome_to_system_nam "" $values 0 0]
set body [lang::message::lookup $locale acs-subsite.lt_To_confirm_your_regis "" $values 0 0]

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
