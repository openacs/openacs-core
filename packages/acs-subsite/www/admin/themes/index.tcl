ad_page_contract {
    Themes

    @author Gustaf Neumann
    @creation-date 2017-01-20
} {
    {rename_theme ""}
}

security::csrf::new

set doc(title) [_ acs-subsite.Themes]
set context [list $doc(title)]

set subsite_node_id [ad_conn subsite_node_id]

list::create \
    -name themes \
    -multirow themes \
    -key key \
    -pass_properties rename_theme \
    -page_query_name select_themes \
    -elements {
        edit {
            sub_class narrow
            display_template {
                <if @themes.active_p;literal@ true>
                <adp:icon name="edit" title="#acs-subsite.Edit_this_theme#">
                </if>
            }
            link_url_eval {[export_vars -base view { {theme $key} }]}
            link_html { title "#acs-subsite.Edit_this_theme#" }
        }

        key {
            label "[_ acs-subsite.Key]"
        }
        name {
            label "[_ acs-subsite.Name]"
        }
        usage_count {
            label "[_ acs-subsite.Usage]"
            html {style "text-align: center;"}

        }
        active_p {
            label "[_ acs-subsite.Active_theme]"
            display_template {
                <if @themes.active_p;literal@ true>
                <adp:icon name="radio-checked" title="#acs-subsite.Modified_theme#">
                </if>
                <else>
                <include src="/packages/acs-subsite/lib/admin-post-action" url="@themes.select_url;literal@" label="#acs-subsite.Select_theme#" icon="radio-unchecked" icon_only_p="1">
                </else>
            }
            html { align center }
        }
        modified_p {
            label "[_ acs-subsite.Modified_theme]"
            display_template {
                <if @themes.modified_p;literal@ true>
                <if @rename_theme@ eq @themes.key;literal@>
                <form method="post" name="rename_theme" action="save-new">
                <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
                <div>
                <label for="new-theme">New key: </label>
                <input id="new-theme" name="new_theme" type="text" value="@themes.key@" size="40"><br>
                <label for="new-name">New name: </label>
                <input id="new-name" name="new_name" type="text" value="@themes.name@" size="40"><br>
                <input type="submit" value="Save New"></div>
                </form>
                </if>
                <else>
                <adp:icon name="radio-checked" title="#acs-subsite.Modified_theme#">
                <a href="./?rename_theme=@themes.key;literal@">Save new</a>
                </else>
                </if>
            }
            html { align center }
        }
        delete {
            sub_class narrow
            display_template {
                <if @themes.usage_count;literal@ eq 0>
                <include src="/packages/acs-subsite/lib/admin-post-action" url="@themes.delete_url;literal@" label="#acs-subsite.Delete_this_theme#" icon="trash" icon_only_p="1">
                </if>
            }
        }
    }

set subsite_id [ad_conn subsite_id]
set currentThemeKey [parameter::get -parameter ThemeKey -package_id $subsite_id]

set package_keys [subsite::package_keys]
db_multirow -extend {active_p modified_p delete_p usage_count select_url delete_url} themes select_themes {} {
    set select_url [export_vars -base set {{theme $key}}]
    set delete_url [export_vars -base delete {{theme $key}}]
    set active_p [expr {$currentThemeKey eq $key}]
    set modified_p [expr {$active_p && [subsite::get_theme_subsites \
                                            -theme $key \
                                            -subsite_id $subsite_id \
                                            -unmodified] eq ""}]
    set usage_count [db_string count_theme_usages [subst {
        select count(*)
        from apm_parameters p, apm_parameter_values v
        where p.parameter_name = 'ThemeKey'
        and   p.package_key in ([ns_dbquotelist $package_keys])
        and   p.parameter_id = v.parameter_id
        and   v.attr_value = :key
    }]]
}


# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
