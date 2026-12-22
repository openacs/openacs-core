ad_include_contract {
    Render a protected administration action as a POST form.
} {
    url:localurl,notnull
    label:allhtml,notnull
    {button_id ""}
    {icon:token ""}
    {icon_only_p:boolean 0}
    {presentation:oneof(link|button) link}
    {title:allhtml ""}
    {label_parts:allhtml ""}
    {icon_position:oneof(before|after) before}
}
set form_html [subsite::admin::post_form -url $url -label $label -id $button_id \
                   -icon $icon -icon_only=$icon_only_p -presentation $presentation \
                   -title $title -label_parts $label_parts -icon_position $icon_position]
