#!/usr/bin/env bash
# Makes the everyday token of glab and logs glab in with it:
#   fnox exec -P gitlab-admin -- ~/dotfiles/home/.config/fnox/glab-everyday.sh
# It works with merge requests and issues and reads code and CI. Settings,
# members, variables, hooks, keys and tokens are left to the gitlab-admin profile.
# A name the server does not know in these lists ends in a 500 without a reason;
# the known ones: glab api graphql -f query='{ accessTokenPermissions { name } }'
set -euo pipefail; set +x
host=gitlab.hexlet.io
projects='read_project read_group read_repository read_code read_commit read_branch
  read_repository_tag read_protected_branch read_merge_request create_merge_request
  update_merge_request merge_merge_request approve_merge_request subscribe_merge_request
  read_merge_request_approval_rule read_work_item create_work_item update_work_item
  read_label create_label update_label read_pipeline read_job read_job_artifact
  read_pipeline_schedule read_release read_wiki read_event read_member use_global_search'
account='read_user read_project read_group read_namespace read_merge_request
  read_work_item read_pipeline read_event read_todo use_global_search'

api() { curl -sS --fail-with-body -K <(printf 'header = "PRIVATE-TOKEN: %s"\n' "$GITLAB_TOKEN") "$@"; }
user=$(api "https://$host/api/v4/user" | jq -r .id)
answer=$(jq -n --arg p "$projects" --arg a "$account" --arg day "$(date -v+364d +%F)" '
  def words: [splits("\\s+")];
  {name: "glab everyday, fine-grained", expires_at: $day, granular_scopes: [
    {access: "all_memberships", permissions: ($p | words)},
    {access: "user", permissions: ($a | words)}]}' |
  api -X POST -H 'Content-Type: application/json' -d @- "https://$host/api/v4/users/$user/personal_access_tokens")
# --git-protocol ssh keeps glab from handing this token to git as well: git has a
# login of its own, see .gitconfig, and would take this one, which cannot fetch.
jq -r .token <<<"$answer" | env -u GITLAB_TOKEN glab auth login --hostname "$host" --git-protocol ssh --stdin
jq -r '"token \(.id), expires \(.expires_at)"' <<<"$answer"
