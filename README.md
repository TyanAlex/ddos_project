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

## How to run the lab

```bash
cd lab
./setup.sh       # build the containers and the private network
./run_all.sh     # run every test and save the numbers into results
./analyze.sh     # print a short summary of the numbers
```

To see the results page, open **dashboard.html** in any web browser.

For the live classroom demo we use this script.

```bash
cd lab
./live_demo.sh
```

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
