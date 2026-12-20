# bash completion for `run`
_run() {
  local cur=${COMP_WORDS[COMP_CWORD]}
  local prev=${COMP_WORDS[COMP_CWORD - 1]}
  local opts="-n --no-compile --skip-compile -f --flags --clean --no-art -l --list -h --help -V --version"

  case $prev in
    -f | --flags) return 0 ;; # free-form value
  esac

  if [[ $cur == -* ]]; then
    mapfile -t COMPREPLY < <(compgen -W "$opts" -- "$cur")
  else
    mapfile -t COMPREPLY < <(compgen -f -- "$cur")
  fi
}
complete -o filenames -o bashdefault -F _run run
