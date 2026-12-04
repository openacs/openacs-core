<master>
<property name="doc(title)">Add a user</property>
<property name="context">@context;literal@</property>

<p>@first_names@ @last_name@ has been added.</p>

<if @invitation_available_p;literal@ true>
  <p>Send an invitation to @email@ with a single-use link to set a password.
  The link expires after 30 minutes.</p>
  <form method="post" action="user-add-3">
    @export_vars;noquote@
    <if @::__csrf_token@ defined>
      <input type="hidden" name="__csrf_token" value="@::__csrf_token;literal@">
    </if>
    <button type="submit" name="send_invitation" value="1">Send invitation</button>
  </form>
</if>
<else>
  <p>Password setup invitations are available only for local accounts with an email address.</p>
</else>
<p><a href="@referer@">Return to user administration</a></p>
