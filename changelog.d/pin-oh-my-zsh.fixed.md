- Dev container image pins Oh My Zsh and Powerlevel10k to commits and
  turns off Oh My Zsh's update prompt. Before, every build ran Oh My
  Zsh's installer from `master` unverified, and answering the prompt
  pulled `master` into the running container.
