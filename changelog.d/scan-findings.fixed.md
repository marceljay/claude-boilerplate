- Dev container image installs Debian's pending security fixes
  (`apt-get upgrade` on bookworm) at build time, and the security scan
  ignores kernel-header CVEs and npm's bundled tar 7.x (until 2027-02-15),
  neither of which the image can fix. Findings now also print to the job
  log.
