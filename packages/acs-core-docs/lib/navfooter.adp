<!-- Begin of navfooter.adp -->
<div class="navfooter">
    <span class="docs-nav-prev">
   <if @leftLink@ not nil>
        <a accesskey="p" href="@leftLink@" class="arrow_box-left">@leftLabel@</a>
   </if>
        <br><span style="color:#696969;display:block;margin-top:3px;">@leftTitle@</span>
    </span>
    <span class="docs-nav-center">
        <a accesskey="h" href="@homeLink@">@homeLabel@</a>
        <br><a accesskey="u" href="@upLink@">@upLabel@</a>
    </span>
    <span class="docs-nav-next">
        <if @rightLink@ not nil>
        <a accesskey="n" href="@rightLink@"  class="arrow_box">@rightLabel@</a>
	</if>
        <br>
	<span style="color:#696969;display:block;margin-top:3px;">@rightTitle@</span>
    </span>
</div>
<!-- End of navfooter.adp -->