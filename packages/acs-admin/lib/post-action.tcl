ad_include_contract {
    Render a protected administration action as a POST form.
} {
    url:localurl,notnull
    label:allhtml,notnull
    {button_id ""}
    {icon:token ""}
    {icon_only_p:boolean 0}
}
set form_html [acs_admin::post_form -url $url -label $label -id $button_id \
                   -icon $icon -icon_only=$icon_only_p]
