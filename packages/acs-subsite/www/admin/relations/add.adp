<master>
<property name="context">@context;literal@</property>
<property name="doc(title)">Add @role_pretty_name;literal@ to @group_info.group_name;literal@</property>

<blockquote>

<if @party_id@ nil>
  <if @allow_out_of_scope_p;literal@ false>
    Search for an existing @object_type_two_name@ from this subsite by name or email.
    <br>
    If the @object_type_two_name@ that you want to add as @role_pretty_name@
    to @group_info.group_name@ cannot be found, then you can either
    <ul>
    <li><a href="@add_out_of_scope_url@">select an existing @object_type_two_name@ from the system</a>, or
    <li><a href="@add_party_url@">add a new @object_type_two_name@ to the system</a>.
    </ul>
  </if><else>
    Search for an existing @object_type_two_name@ from the system by name or email.
    <br>
    To restrict your search, you can
    <a href="@add_in_scope_url@">select an existing @object_type_two_name@ from this subsite</a>. 
    <br>
    You can also 
    <a href="@add_party_url@">add a new @object_type_two_name@ to the system</a>.
  </else>
</if>
<else>
Add @party_name@ as @role_pretty_name@ of @group_info.group_name@ . . .
</else>
<p>

<if @party_id@ nil>
  <form method="get" action="add">
    @party_search_fields;noquote@
    <label for="party-search">Search by name or email</label>
    <input id="party-search" type="search" name="party_search" value="@party_search@" required>
    <button type="submit">Search</button>
  </form>
  <if @party_search_message@ not nil>
    <p>@party_search_message@</p>
  </if>
</if>
<if @party_id@ not nil or @has_party_options_p;literal@ true>
  <formtemplate id="add_relation"></formtemplate>
</if>

</blockquote>
