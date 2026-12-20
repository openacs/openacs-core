ad_library {

    Test cases for tcl/lang-util-procs.tcl

}

aa_register_case -cats {api smoke production_safe} -procs {
    lang::util::replace_adp_text_with_message_tags
    lang::util::submit_value_indices
} test_submit_value_localization {
    Report and replace literal submit values without changing other inputs.
} {
    set path [ad_tmpnam]
    try {
        foreach {source expected} {
            {<input type="submit" value="Yes, I'm sure" />} 1
            {<INPUT VALUE='Save draft' TYPE=SUBMIT>} 1
            {<input type=submit value=Save>} 1
            {<input disabled type="submit" name="action" value="Save > continue">} 1
            {<input type="submit" value="Save &amp; continue">} 1
            {<input type='submit' value='Save &quot;draft&quot;'>} 1
            {<input data-note="type=hidden value=Ignore" value="Save" type="submit">} 1
            {<input type="hidden" value="opaque_id">} 0
            {<input type="text" value="User data">} 0
            {<input type="button" value="Not a submit">} 0
            {<input value="No submit type">} 0
            {<input type="submit">} 0
            {<input type="submit" value="">} 0
            {<input type="submit" value="   ">} 0
            {<input type="submit" value="123">} 0
            {<input type="submit" value="&raquo;">} 0
            {<input type="submit" value="@label@">} 0
            {<input type="submit" value="Save @user.name@">} 0
            {<input type="submit" value="#acs-kernel.common_Save#">} 0
            {<input type="submit" value="<#Save Save#>">} 0
            {<input type="submit" value="[_ my-package.Save]">} 0
            {<input type="submit" value="$label">} 0
            {<input type=hidden type=submit value="Opaque value">} 0
            {<input type=submit type=hidden value="Save">} 1
            {<input type=submit value="First label" value="Second label">} 1
            {<input type=" submit " value="Not a submit type">} 0
            {<!-- <input type="submit" value="Example only"> -->} 0
            {<script>var html = '<input type="submit" value="Example only">';</script>} 0
            {<style>/* <input type="submit" value="Example only"> */</style>} 0
            {<textarea><input type="submit" value="User data"></textarea>} 0
            {<% set html {<input type="submit" value="Example only">} %>} 0
        } {
            set fp [open $path w];puts -nonewline $fp $source;close $fp
            set report [lang::util::replace_adp_text_with_message_tags $path report]
            aa_equals "Report count for $source" [llength [lindex $report 0]] $expected
            set fp [open $path];set actual [read $fp];close $fp
            aa_equals "Report leaves source untouched" $actual $source
        }
        set source {<p>Before</p><input type=submit value=Save><span>After</span><input TYPE=submit value='Cancel'>}
        set fp [open $path w];puts -nonewline $fp $source;close $fp
        set report [lang::util::replace_adp_text_with_message_tags $path report]
        aa_equals "Text and attribute candidates share document order" \
            [lmap pair [lindex $report 0] {lindex $pair 0}] {Before Save After Cancel}
        lang::util::replace_adp_text_with_message_tags $path write {Before {} After Cancel}
        set fp [open $path];set actual [read $fp];close $fp
        aa_equals "Skipping one attribute preserves later key positions" $actual \
            "<p><#Before Before#></p><input type=submit value=Save><span><#After After#></span><input TYPE=submit value='<#Cancel Cancel#>'>\n"
        set fp [open $path.orig];set backup [read $fp];close $fp
        aa_equals "Original source is backed up" $backup $source
        file delete $path.orig

        foreach {source expected} {
            {<input type=submit value=Save>} {<input type=submit value="<#Label Save#>">}
            {<input type='submit' value='Save draft'>} {<input type='submit' value='<#Label Save draft#>'>}
            {<input type="submit" value="Save > continue">} {<input type="submit" value="<#Label Save > continue#>">}
            {<input type="submit" value="  Save  ">} {<input type="submit" value="  <#Label Save#>  ">}
        } {
            set fp [open $path w];puts -nonewline $fp $source;close $fp
            lang::util::replace_adp_text_with_message_tags $path write Label
            set fp [open $path];set actual [read $fp];close $fp
            aa_equals "Write preserves attribute quoting and context" $actual "$expected\n"
            aa_equals "A second report does not relocalize a temporary tag" \
                [llength [lindex [lang::util::replace_adp_text_with_message_tags $path report] 0]] 0
            file delete $path.orig
        }
        set source [string repeat {<input type=submit value=Save>} 1001]
        set fp [open $path w];puts -nonewline $fp $source;close $fp
        set report [lang::util::replace_adp_text_with_message_tags $path write]
        set fp [open $path];set actual [read $fp];close $fp
        aa_equals "Conservative snippet limit is retained" [llength [lindex $report 0]] 1000
        aa_true "Unprocessed tail is not truncated" [string match "*<input type=submit value=Save>\n" $actual]
    } finally {
        file delete -force $path $path.orig
    }
}


aa_register_case \
    -cats {smoke api production_safe} \
    -procs {lang::util::get_tcl_message_keys} \
    test_tcl_message_keys {
        Count literal Tcl message-key references without evaluating source.
    } {
        foreach {source expected} {
            {set x [_ my-package.First]} {my-package.First}
            {set x [::_ my-package.First]} {my-package.First}
            {set x [ _ "my-package.First"]} {my-package.First}
            {set x [_ {my-package.First}]} {my-package.First}
            {_ my-package.First} {my-package.First}
            {set x 1; _ my-package.First} {my-package.First}
            {set x [_ my-package.First [list value $value]]} {my-package.First}
            {set x [_ my-package.First]; set y [_ my-package.First]} {my-package.First my-package.First}
            {set x "#my-package.First# [_ my-package.Second] #my-package.Third#"} {my-package.First my-package.Second my-package.Third}
            {set x [_ pkg:part.Key_name-2]} {pkg:part.Key_name-2}
            {set x [_ $key]} {}
            {set x [_ "my-package.$key"]} {}
            {set x [_ my-package.First$key]} {}
            {set x [_ "my-package.First"$suffix]} {}
            {set x [_ not_qualified]} {}
            {set x [_ my-package.First.extra]} {}
            {set x [other_command my-package.First]} {}
            {set _ my-package.First} {}
            {set x <#New_key New text#>} {}
            {} {}
        } {
            aa_equals "Literal references in '$source'" \
                [lang::util::get_tcl_message_keys $source] $expected
        }
        set source [string map [list @CONT@ "\\\n"] {set x [_ @CONT@    my-package.First]}]
        aa_equals "Backslash-newline before key" \
            [lang::util::get_tcl_message_keys $source] {my-package.First}
        set ::acs_lang_tcl_scan_executed 0
        try {
            set source {set ::acs_lang_tcl_scan_executed 1; set x [_ my-package.First]}
            aa_equals "Source is scanned" [lang::util::get_tcl_message_keys $source] {my-package.First}
            aa_equals "Source is never executed" $::acs_lang_tcl_scan_executed 0
        } finally {
            unset ::acs_lang_tcl_scan_executed
        }
    }


aa_register_case \
    -cats {smoke api production_safe} \
    -procs {
        lang::util::edit_lang_key_url
    } \
    test_edit_lang_key_url {

        Test for lang::util::edit_lang_key_url

    } {
        set url [lang::util::edit_lang_key_url \
                     -message somemessage \
                     -package_key package_key]
        aa_equals "Invalid message key returns empty URL" \
            $url ""

        set url [lang::util::edit_lang_key_url \
                     -message package_key.somemessage \
                     -package_key package_key]
        aa_false "Message was start with <package_key>." {
            $url eq ""
        }

        set url [lang::util::edit_lang_key_url \
                     -message "#package_key.somemessage#" \
                     -package_key package_key]

        aa_false "Message may be surrounded by '#'" {
            $url eq ""
        }

        aa_false "URL is a local URL" [util_complete_url_p $url]
        aa_true "URL contains the message key" {
            [string first somemessage $url] >= 0
        }

        aa_true "URL contains the current_locale" {
            [string first [ad_conn locale] $url] >= 0
        }

        aa_true "URL contains the return_url" {
            [string first [ns_urlencode [ad_return_url]] $url] >= 0
        }

    }

aa_register_case \
    -cats {smoke api production_safe} \
    -procs {
        lang::util::message_key_regexp
        lang::util::message_tag_regexp
    } \
    test_message_regexp {
        Test regexp api
    } {
        aa_section lang::util::message_key_regexp

        set r [lang::util::message_key_regexp]

        set values {
            "#apackage.amessage#" true
            "#apackage.amessage" false
            "#apackageamessage#" false
            "apackage.amessage" false
            "#alongpackage.m#" true
        }
        foreach {v e} $values {
            aa_${e} "'$v'" [regexp $r $v]
        }

        aa_section lang::util::message_tag_regexp
        set r [lang::util::message_tag_regexp]

        set values {
            "<#apackage amessage#>" true
            "<#apackageamessage#>" false
            "<#apackage.amessage#>" false
            "#apackage.amessage#>" false
            "<#apackage.amessage#" false
            "apackage.amessage" false
            "<#apackage a message with spaces#>" true
        }
        foreach {v e} $values {
            aa_${e} "'$v'" [regexp $r $v]
        }

    }

aa_register_case \
    -cats {smoke api production_safe} \
    -procs {
        lang::util::localize
        lang::util::localize_list_of_lists
    } \
    test_localize_list_of_lists {
        Test localizeing of a list of lists
    } {
        set list_of_lists [list]
        set list_of_expected [list]
        #
        # Avoid messages containing percentages
        #
        db_foreach get_messages {
            select message_key, package_key
            from lang_messages
            where package_key = 'acs-lang'
            and not message like '%\%%'  
            fetch first 10 rows only
        } {
            lappend list_of_lists [list \
                                       "Test 1 #${package_key}.${message_key}#" \
                                       "Test 2 #${package_key}.${message_key}#" \
                                       "Test 3 #${package_key}.${message_key}#"]
            lappend list_of_expected [list \
                                          [lang::util::localize "Test 1 #${package_key}.${message_key}#"] \
                                          [lang::util::localize "Test 2 #${package_key}.${message_key}#"] \
                                          [lang::util::localize "Test 3 #${package_key}.${message_key}#"]]
        }

        set result [lang::util::localize_list_of_lists -list $list_of_lists]

        foreach r $result e $list_of_expected {
            aa_equals "Result is expected" \
                $r $e
        }
    }

aa_register_case \
    -cats {smoke api} \
    -procs {
        lang::util::translator_mode_set
        lang::util::translator_mode_p
    } \
    test_translator_mode {
        Test localizeing of a list of lists
    } {
        lang::util::translator_mode_set 0
        aa_false "Translator mode is off" [lang::util::translator_mode_p]

        lang::util::translator_mode_set 1
        aa_true "Translator mode is on" [lang::util::translator_mode_p]

        lang::util::translator_mode_set false
        aa_false "Translator mode is off" [lang::util::translator_mode_p]

        lang::util::translator_mode_set true
        aa_true "Translator mode is on" [lang::util::translator_mode_p]

        lang::util::translator_mode_set 0
        aa_false "Translator mode is off" [lang::util::translator_mode_p]
    }


aa_register_case -cats {api smoke} -procs {
    lang::util::direction_for_locale
} locale_text_direction {
    Locale direction is metadata, including script overrides, and changes can be reloaded.
} {
    set fixture_locale "zz_[string range [ns_uuid] 0 7]"
    set unknown_locale "unknown_$fixture_locale"
    aa_run_with_teardown -rollback -test_code {
        set label "Direction fixture $fixture_locale"
        db_dml insert_direction_locale {
            insert into ad_locales (locale, language, country, label, nls_language, enabled_p, direction)
            values (:fixture_locale, 'ar', 'ZZ', :label, 'Test', 'f', 'ltr')
        }
        aa_equals "Explicit LTR script override wins over Arabic language" \
            [lang::util::direction_for_locale $fixture_locale] ltr
        db_dml update_direction_locale {
            update ad_locales set direction='rtl' where locale=:fixture_locale
        }
        db_flush_cache -cache_key_pattern ad_lang_direction_$fixture_locale
        aa_equals "Changed direction is visible after cache invalidation" \
            [lang::util::direction_for_locale $fixture_locale] rtl
        aa_equals "Unknown locale has a safe default" \
            [lang::util::direction_for_locale $unknown_locale] ltr
    } -teardown_code {
        db_flush_cache -cache_key_pattern ad_lang_direction_$fixture_locale
        db_flush_cache -cache_key_pattern ad_lang_direction_$unknown_locale
    }
}
