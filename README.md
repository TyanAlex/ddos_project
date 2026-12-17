# DDoS Attacks and Defense

![Title slide](images/slide_cover.png)

A term project for **CSCI 345 Computer Networks** at the New York Institute of Technology, Fall 2026.

We built a small and safe lab to answer one question. How much does a DDoS attack hurt a normal user, and can a simple firewall stop it. Everything runs on one laptop inside Docker containers on a private network with no internet access, so no real website is ever touched.

> **Please read.** Every attack in this project only hits our own practice server inside this isolated lab. Do not run these tools against any website, network, or device that you do not own.

***

## What is a DDoS attack

![What is DDoS](images/slide_ddos.png)

A DDoS (Distributed Denial of Service) attack is when many computers flood one server with traffic at the same time. The server gets so busy that real users can no longer reach it. The goal is not to steal data. The goal is to make the service go down.

A plain DoS attack comes from one machine. A DDoS attack comes from many machines at once, which makes it much harder to block.

***

## Attack vs defense

![Attack versus defense](images/slide_attackdef.png)

Our project has two sides. One side runs the attack and tries to take the server down. The other side runs the defense and tries to keep the server up for real users. The hard part of defense is blocking the flood without blocking real people by mistake.

***

## Tools we used

You only install **Docker** and a **web browser** yourself. Everything else already lives inside the containers, so you do not set those up by hand.

* **Docker Desktop.** Runs all the containers. This is the only big thing to install.
* **A web browser.** Any browser works. You use it to open the results page.
* **nginx.** The web server running on the victim container. This is the target.
* **ApacheBench, also called ab.** Sends the HTTP flood from the attacker containers.
* **hping3.** Sends the SYN flood from the attacker containers.
* **iptables.** The firewall on the victim container. This is our defense.
* **curl.** The normal user container uses it to load the page and time each load.
* **Bash scripts.** Small helper scripts in the lab folder that build the lab and run the tests for you.

***

## The lab

Four small containers sit on one private Docker network with no way out to the internet.

* **victim.** An nginx web server with a small CPU cap. This is the target.
* **client.** A normal user. It loads the page many times and writes down how long each load takes.
* **attacker** and **attacker2.** Two flood machines. They run the attack using ApacheBench and hping3.

The defense is a firewall rule on the victim. It uses iptables with a per source connection limit, so one address cannot hold too many connections at once.

***

## What we found

![Results dashboard](images/dashboard.png)

In plain words.

* **Baseline, no attack.** The page loads in about 1 ms and every request works.
* **Under attack, two attackers.** The page slows to about 290 ms, some requests fail, and the server CPU is maxed out. That is roughly 250 times slower for the real user.
* **With the firewall on.** The service goes right back to about 1 ms and 100 percent success. The defense worked.

We also tested a SYN flood. It had no real effect here, because the modern network stack inside the container absorbed it. That is an honest finding and a good talking point. The application layer flood was far more effective than the transport layer flood against this server.

***

## Setup guide, step by step

This is for a groupmate or anyone who has never run the project before.

### Step 1. Install Docker Desktop

**On a Mac**
1. Go to the Docker website at docker.com and open the Download page.
2. Choose **Docker Desktop for Mac**. Pick **Apple Silicon** if your Mac has an M1, M2, M3, or M4 chip. Pick **Intel** for an older Mac. If you are not sure, open the Apple menu, choose About This Mac, and look at the chip line.
3. Open the downloaded file and drag Docker into Applications.
4. Open Docker from Applications. Wait until the little whale icon in the top menu bar stops moving and shows that Docker is running.

**On Windows**
1. Go to docker.com and open the Download page.
2. Choose **Docker Desktop for Windows** and run the installer. If it asks to turn on WSL 2 or the virtual machine feature, say yes. Restart the computer if it asks.
3. Open Docker Desktop and wait until it says it is running.
4. Our helper scripts are written for a Unix style terminal. On Windows, run all the commands below inside **WSL** (Ubuntu) or **Git Bash**, not in PowerShell. That way the commands match exactly.

**On Linux**
1. Install Docker Engine for your distribution from docker.com.
2. Make sure your user can run Docker, then continue below.

### Step 2. Get the project

In a terminal, run these two lines.

```bash
git clone https://github.com/TyanAlex/ddos_project.git
cd ddos_project
```

If you do not use git, you can instead click the green **Code** button on the GitHub page, choose **Download ZIP**, unzip it, and open that folder in a terminal.

### Step 3. Build the lab

```bash
cd lab
./setup.sh
```

This builds the four containers and the private network. The first run takes a few minutes because it downloads the base images. Later runs are fast.

### Step 4. Check that it is running

```bash
docker ps
```

You should see four containers in the list. **victim**, **client**, **attacker**, and **attacker2**. If you see them, the lab is up.

### Step 5. Open the results page

* **Mac.** `open dashboard.html`
* **Windows.** `start dashboard.html`
* **Any system.** Just open the dashboard.html file by double clicking it, or drag it into a browser tab.

***

## Running the tests

From inside the lab folder.

```bash
cd lab
./run_all.sh     # run every test and save the numbers into results
./analyze.sh     # print a short summary of the numbers
```

The raw numbers land in the lab/results folder as CSV files. Open dashboard.html again to see them as a graph and a table.

***

## The live demo we did in class

In class we also ran the lab live on a Wi-Fi router that the professor brought, so the whole room could watch it happen in real time. One important point. Even on the router, the attack still only hits our own victim container at the address **172.30.0.10** inside Docker. It never touches the router, the other machines, or anything on that network. The router was just the internet connection for the laptop during the demo.

We used two terminal windows side by side. We call them Terminal A and Terminal B.

**Before you start.** Make sure Docker is running.

```bash
docker ps
```

If the lab is not up yet, build it.

```bash
bash ~/Documents/Fall_Semester_2026/ddos_project/lab/setup.sh
```

Open the dashboard so the room can see the results page.

```bash
open ~/Documents/Fall_Semester_2026/ddos_project/dashboard.html
```

### Terminal A. The normal user

Say this out loud. This is a normal user loading our page twice a second. The first number is the load time and the second is the result. 200 means success. Right now it is instant.

```bash
while true; do docker exec client curl -s --max-time 2 -o /dev/null -w "%{time_total}s  HTTP %{http_code}\n" http://172.30.0.10/; sleep 0.5; done
```

### Terminal B. Start the attack

Say this out loud. Two machines are flooding the server now. Watch Terminal A. The real user jumps to one or two seconds, and the 000 results are requests that failed completely.

```bash
docker exec -d attacker sh -c 'for i in 1 2 3 4; do ab -t 60 -n 9000000 -c 500 http://172.30.0.10/ & done; wait'
docker exec -d attacker2 sh -c 'for i in 1 2 3 4; do ab -t 60 -n 9000000 -c 500 http://172.30.0.10/ & done; wait'
```

### Terminal B. Turn on the firewall

Say this out loud. The firewall blocks the flood machines, which each open hundreds of connections, but it lets the real user through. Watch Terminal A go back to instant, even though the attack is still running.

```bash
docker exec victim iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 20 --connlimit-mask 32 -j DROP
```

### Terminal B. Stop and reset

This stops both attackers and clears the firewall rule so the lab is clean for the next run.

```bash
docker exec attacker pkill ab; docker exec attacker2 pkill ab; docker exec victim iptables -F
```

Then press **Control and C** in Terminal A to stop the normal user.

***

## What is in this repo

* **dashboard.html.** A single page that shows the results with a graph and a table. Open it in a browser.
* **lab/.** All the Docker files and scripts. This includes setup.sh, run_all.sh, measure.sh, analyze.sh, and live_demo.sh, plus the raw numbers in lab/results.
* **images/.** The pictures used in this README.

***

## Team

Add the team member names here.

## Course

CSCI 345 Computer Networks. New York Institute of Technology. Fall 2026.
