<master>
<property name="doc(title)">Send password reset link</property>
<property name="context">@context;literal@</property>

<if @local_p;literal@ false>
  <p>Reset this user's password through the account's authentication authority.</p>
  <form method="post" action="password-reset">
    @form_fields;noquote@
    <input type="hidden" name="__csrf_token" value="@csrf_token@">
    <button type="submit">Reset password</button>
  </form>
</if>
<elseif @email@ not nil>
  <p>Send a single-use password reset link to @email@. The link expires after
  30 minutes. The current password remains valid until the user sets a new one.</p>
  <form method="post" action="password-reset">
    @form_fields;noquote@
    <input type="hidden" name="__csrf_token" value="@csrf_token@">
    <button type="submit">Send password reset link</button>
  </form>
</if>
<else>
  <p>This account has no email address for password recovery.</p>
</else>
<p><a href="@return_url@">Return to user administration</a></p>
