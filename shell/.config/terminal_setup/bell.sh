bell() {
  local rc=$?
  printf '\a'
  return "$rc"
}
