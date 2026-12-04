<master>
<property name="doc(title)">Verify your email address</property>

<p>Verify your email address to continue and set your password.</p>
<form method="post" action="verify-password-setup">
  @form_fields;noquote@
  <input type="hidden" name="__csrf_token" value="@csrf_token@">
  <button type="submit">Verify email and continue</button>
</form>
