<master>
<property name="context">@context;literal@</property>
<property name="doc(title)">Create relational segment</property>
<property name="focus">segment_new.segment_name</property>

You are creating a segment to represent all @role_pretty_plural@ of 
<if @subsite_group_id@ eq @group_id@>
    <a href="../groups/index?view_by=rel_type">@group_name@</a>
</if>
<else>
    <a href="../groups/one?group_id=@group_id@">@group_name@</a>
</else>

<p>

<form name="segment_new" method="post" action="new-3">
  <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
@export_vars;noquote@
<div>
Segment Name:
  <input type="text" name="segment_name" maxlength="230">
</div>
<div>
<input type="submit" value="Create">
</div>
</form>

