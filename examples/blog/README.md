# Blog

Posts with tags, and comments that wait for a moderator.

```sh
BLOG_PASSWORD=... yerux run src/main.yx -- createsuperuser blog.json admin
BLOG_SESSION_KEY=... yerux run src/main.yx -- serve blog.json 8000
```

- `/` lists the published posts (`/?tag=news` narrows it); `/post/<slug>/` shows one and takes comments.
- A comment is `pending` until someone approves it in `/admin/comment/`: filter by status, tick the rows and
  run "Approve" or "Reject".
- To make a moderator, add a user in the admin and put them in the group `moderators`, which may see posts and
  change or delete comments.
- The comment form has a CSRF token, a field people do not see to catch bots, and a limit on comments per
  minute for the whole site.
