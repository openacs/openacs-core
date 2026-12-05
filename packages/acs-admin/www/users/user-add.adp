<master>
<property name="doc(title)">Add a user</property>
<property name="focus">register.email</property>
<property name="context">@context;literal@</property>

<form method="get" action="user-add">
  <label for="registration-authority">#acs-admin.Authority_name#</label>
  <select name="authority_id" id="registration-authority">
    <multiple name="registration_authorities">
      <if @registration_authorities.selected_p;literal@ true>
        <option value="@registration_authorities.id@" selected>@registration_authorities.label@</option>
      </if>
      <else>
        <option value="@registration_authorities.id@">@registration_authorities.label@</option>
      </else>
    </multiple>
  </select>
  <button type="submit">#acs-subsite.Continue#</button>
</form>

<include src="@user_new_template;literal@" next_url="@next_url;literal@" self_register_p="0" admin_invitation_p="1" authority_id="@authority_id;literal@">
