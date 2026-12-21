ad_include_contract {
    Render a protected administration action as a POST form.
} {
    url:localurl,notnull
    label:allhtml,notnull
    {button_id ""}
}
set form_html [acs_admin::post_form -url $url -label $label -id $button_id]
