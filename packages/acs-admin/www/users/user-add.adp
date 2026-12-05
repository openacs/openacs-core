<master>
<property name="doc(title)">Add a user</property>
<property name="focus">register.email</property>
<property name="context">@context;literal@</property>

<if @registration_authorities:rowcount@ gt 1>
<form method="get" action="user-add">
  <fieldset>
    <legend>#acs-admin.Registration_authority#</legend>
    <label for="registration-authority">#acs-admin.Authority_name#</label>
    <select name="authority_id" id="registration-authority" aria-describedby="registration-authority-help">
      <multiple name="registration_authorities">
        <if @registration_authorities.selected_p;literal@ true>
          <option value="@registration_authorities.id@" selected>@registration_authorities.label@</option>
        </if>
        <else>
          <option value="@registration_authorities.id@">@registration_authorities.label@</option>
        </else>
      </multiple>
    </select>
    <noscript><button type="submit">#acs-admin.Use_selected_authority#</button></noscript>
    <p id="registration-authority-help">#acs-admin.Registration_authority_help#</p>
  </fieldset>
</form>
</if>

<if @registration_authorities:rowcount@ gt 1>
  <h2>#acs-admin.Registration_account_details#</h2>
</if>
<include src="@user_new_template;literal@" next_url="@next_url;literal@" self_register_p="0" admin_invitation_p="1" authority_id="@authority_id;literal@">
