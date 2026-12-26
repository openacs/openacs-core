<if @registries:rowcount;literal@ gt 0>
  <h5>#acs-subsite.external_identity_providers_title#</h5>
  <ul>
    <multiple name="registries">
      <if @registries.login_url@ not nil>
        <li><a href="@registries.login_url@">Login via @registries.name@</a>
      </if>
    </multiple>
  </ul>
  <if @show_remember_form_p;literal@ true>
    <form method="post" action="@remember_url@">
      <input type="hidden" name="return_url" value="@return_url@">
      <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
      <label><input type="checkbox" name="remember_p" value="1">
        #acs-subsite.Keep_me_logged_in_on_this_device#
      </label>
      <multiple name="registries">
        <if @registries.remember_p;literal@ true>
          <button type="submit" class="btn btn-default btn-outline-secondary"
                  name="registry" value="@registries.registry@">Login via @registries.name@</button>
        </if>
      </multiple>
    </form>
  </if>
</if>