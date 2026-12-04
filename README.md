Names: Meni (Michel) Weingarten & Eran Golani
Link: https://github.com/MeniWeingarten/IT_Project_Eran-Meni

## What broke and how we dealt with it

### 1. The script didn't run on the server: `Permission denied`
**What happened:** After copying the project to the server, running `bin/collect.sh` gave `Permission denied`.
**Why:** The file had no execute permission (`-rw-rw-r--`, no `x`). Git stored it as a regular file, so the permission didn't come with it.
**What we did:** `chmod +x bin/collect.sh`, on both the server and the VM.

### 2. Error 429 (Too Many Requests) from Steam/Discord
**What happened:** The script ran on the server, but 7 requests came back with `curl: (22) The requested URL returned error: 429`, and no sample was saved.
**Why:** The script sends 61 requests back to back with no pause (30 to Steam and 30 to Discord). On the course server all students go out to the internet from the same IP address, so the rate limit fills up quickly.
**What we did:** We added automatic retries to curl (`--retry 3 --retry-delay 5`) and a short pause between requests (`sleep 0.5` for Steam, `sleep 1` for Discord). One run now takes about a minute, which is fine for hourly collection.
*We used Claude to find the cause of this error and to suggest and apply the fix (see "Use of AI tools" below).*

### 3. `curl: command not found` in the VM
**What happened:** When we tested the fixed script in the VM, every request failed with `curl: command not found`.
**Why:** `curl` wasn't installed in the virtual machine (only `jq` was).
**What we did:** `sudo apt install -y curl`.

### 4. The local copy was out of date
**What happened:** On one of our computers the project looked old: `bin/collect.sh` and the samples in `raw/` were missing.
**Why:** Git doesn't sync by itself. The copy stayed as it was when we first downloaded it, because we hadn't run `git pull` since.
**What we did:** `git pull`. From now on each of us starts working with `git pull` and finishes with `git push`.

### 5. Paths in cron
**What we learned:** cron doesn't start in the project folder, and the script writes to `raw/` using a relative path. So the cron line first does `cd` into the project folder, and saves the output and errors to `cron.log`:
```
0 * * * * cd $HOME/IT_Project && ./bin/collect.sh >> $HOME/IT_Project/cron.log 2>&1
```

## Use of AI tools

We used **Claude** (Anthropic) while moving the project to the server and troubleshooting it. Claude looked at our terminal, explained the errors, and suggested fixes, which we reviewed before applying.

- **Permission denied (item 1):** Claude found that `collect.sh` had no execute permission and ran `chmod +x`.
- **Error 429 (item 2):** Claude read `collect.sh`, explained that 429 means "Too Many Requests", and suggested adding `--retry` and `sleep`. It wrote the changed version of the script, and we checked it with `git diff` before committing.
- **curl missing (item 3):** Claude ran the test in the VM and found that `curl` wasn't installed.

Prompts we used (in our own words):
- "please check what went wrong and fix it, I'm trying to check that the script actually works before we automate the process"
- "please add to the collect the fixes you suggest so the file will run inside the VM"
