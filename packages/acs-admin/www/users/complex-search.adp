<master>
<property name="doc(title)">Complex User Search</property>
<property name="context">@context;literal@</property>

<if @criteria:rowcount;literal@ eq 0>
  all matching users
</if><else>
  <if @criteria:rowcount;literal@ eq 1>
    for users matching the criterion:
    <ul>
    <multiple name="criteria">
      <li> @criteria.data@ </li>
    </multiple>
    </ul>
  </if><else>
    for users matching <strong> @combine_method@ </strong> of the criteria:
    <ul>
    <multiple name="criteria">
      <li> @criteria.data@ </li>
    </multiple>
    </ul>
  </else>
</else>

<hr>

<if @page;literal@ gt 1 or @has_next_p;literal@ true>
<if @user_search:rowcount;literal@ gt 0>
  <p>Showing users @first_result@–@last_result@.</p>
</if>

<form method="get" action="complex-search">
  @page_size_form_fields;noquote@
  <input type="hidden" name="page" value="1">
  <label for="user-search-page-size">Users per page</label>
  <select id="user-search-page-size" name="page_size">
    <if @page_size;literal@ eq 50>
      <option value="50" selected>50</option>
    </if><else>
      <option value="50">50</option>
    </else>
    <if @page_size;literal@ eq 100>
      <option value="100" selected>100</option>
    </if><else>
      <option value="100">100</option>
    </else>
    <if @page_size;literal@ eq 1000>
      <option value="1000" selected>1000</option>
    </if><else>
      <option value="1000">1000</option>
    </else>
  </select>
  <button type="submit">Apply</button>
</form>

<nav aria-label="User search pages">
  <if @previous_page_url@ not nil>
    <a href="@previous_page_url@">Previous</a>
  </if>
  <span>Page @page@</span>
  <if @has_next_p;literal@ true>
    <a href="@next_page_url@">Next</a>
  </if>
</nav>
</if>



<if @user_search:rowcount;literal@ eq 0>
  <ul>
    <li>No users found.</li>
  </ul>
</if>
<else>

<ul>
  <multiple name="user_search">
    <li><a href="@target@?user_id=@user_search.user_id@&amp;@user_search.export_vars@&amp;@passthrough_parameters@">@user_search.first_names@ @user_search.last_name@ (@user_search.email@)</a>
    <if @user_search.member_state@ ne "approved">
       <span style="color:red">@user_search.member_state@</span> @user_search.user_finite_state_links;noquote@
    </if>
    </li>
  </multiple>
</ul>

  <if @page;literal@ gt 1 or @has_next_p;literal@ true or @user_search:rowcount;literal@ gt 30>

    <if @only_authorized_p;literal@ false>
      <p>
        We're showing all users, authorized or not (<a href="complex-search?@export_authorize@&amp;only_authorized_p=1">
        show only authorized</a>).
      <p>
    </if><else>
      <p>
        We're only showing authorized users (<a href="complex-search?@export_authorize@&amp;only_authorized_p=0">show all</a>).
      <p>
    </else>

  </if>
</else>



<if @page;literal@ gt 1 or @has_next_p;literal@ true>
<nav aria-label="User search pages">
  <if @previous_page_url@ not nil>
    <a href="@previous_page_url@">Previous</a>
  </if>
  <span>Page @page@</span>
  <if @has_next_p;literal@ true>
    <a href="@next_page_url@">Next</a>
  </if>
</nav>
</if>
