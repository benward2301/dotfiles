#!/usr/bin/env bash

mode=$1
action=$2

HOME_MARK=$'\xe2\x80\x8b'
NO_HIDDEN_MARK=$'\xe2\x80\x8c'
NO_IGNORE_MARK=$'\xe2\x81\xa0'

home= no_hidden= no_ignore=
[[ $FZF_PROMPT == *"$HOME_MARK"* ]] && home=1
[[ $FZF_PROMPT == *"$NO_HIDDEN_MARK"* ]] && no_hidden=1
[[ $FZF_PROMPT == *"$NO_IGNORE_MARK"* ]] && no_ignore=1

case $action in
  info)
    flags=
    [[ -z $no_hidden ]] && flags=H
    [[ -n $no_ignore ]] && flags+=I
    printf '%s' "${home:+󰋜 }$FZF_INFO${flags:+ $flags}"
    exit
    ;;
  home) home=1 ;;
  hidden) [[ -n $no_hidden ]] && no_hidden= || no_hidden=1 ;;
  ignore) [[ -n $no_ignore ]] && no_ignore= || no_ignore=1 ;;
esac

cmd="\"\$FZF_DIR/lib/fd-with-icons.sh\" --type $mode --follow --exclude .git"
[[ -z $no_hidden ]] && cmd+=" --hidden"
[[ -n $no_ignore ]] && cmd+=" --no-ignore"
[[ -n $home ]] && cmd+=" --absolute-path . ~"

printf 'change-prompt(> %s)+reload(%s)' \
  "${home:+$HOME_MARK}${no_hidden:+$NO_HIDDEN_MARK}${no_ignore:+$NO_IGNORE_MARK}" "$cmd"
