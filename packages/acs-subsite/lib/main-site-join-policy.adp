<if @main_site_group_p;literal@ true>
  <div class="main-site-join-policy">
    <p>#acs-subsite.Main_site_join_policy_help#</p>
    <if @closed_registration_warning_p;literal@ true>
      <p class="alert alert-warning" role="alert">#acs-subsite.Main_site_closed_registration_warning#</p>
    </if>
    <if @self_registration_settings_url@ not nil or @registration_approval_settings_url@ not nil>
      <ul>
        <if @self_registration_settings_url@ not nil>
          <li><a href="@self_registration_settings_url@">#acs-subsite.Self_registration_settings#</a></li>
        </if>
        <if @registration_approval_settings_url@ not nil>
          <li><a href="@registration_approval_settings_url@">#acs-subsite.Registration_approval_settings#</a></li>
        </if>
      </ul>
    </if>
  </div>
</if>
