# pingscan

Ping every usable host in an IPv4 range **in parallel** and get a clean ✅ / ❌ list — on screen and in a text file.

Network and broadcast addresses are skipped automatically, because they are not usable hosts.

## What it is good for

- Checking which IPs of a block are **reachable from inside Iran** (Iran access) and which ones are filtered or dead — run it from an Iranian server and from an outside server, then compare the two files.
- Quickly finding which addresses of a freshly delivered /28, /27, /24 … are actually alive before you assign them.
- Watching a range over time: each run writes its own timestamped file, so you can `diff` yesterday against today.
- Finding free (unused) addresses in a subnet before configuring a new server.
- Post-incident checks after a routing, firewall or datacenter change — see in seconds how much of the block came back.
- Home / office LAN discovery: which devices are currently online in `192.168.1.0/24`.
- Sanity-checking a VPN or tunnel: run it through the tunnel and see which destinations survive.
- Feeding a monitoring script — the output file is plain text and trivial to parse.

## Requirements

Any Linux box (tested on Ubuntu) with bash and the standard `ping`. Nothing to install.

## Download and run

```bash
curl -fsSLO https://raw.githubusercontent.com/soheilas/pingscan/main/pingscan.sh
chmod +x pingscan.sh
./pingscan.sh 94.183.154.16/28
```

Or clone it:

```bash
git clone https://github.com/soheilas/pingscan.git
cd pingscan
bash pingscan.sh 94.183.154.16/28
```

Any prefix from /8 to /32 works: `10.0.0.0/22`, `192.168.1.0/24`, `1.2.3.4/32` …

## Options

| Option | Meaning | Default |
| --- | --- | --- |
| `-j` | how many pings run at the same time | `100` |
| `-c` | ping packets per address | `2` |
| `-w` | timeout per ping, in seconds | `1` |
| `-o` | output file name | auto: `pingscan_<range>_<date>.txt` |

Example — a /22 scanned fast, one packet each, into a chosen file:

```bash
bash pingscan.sh 10.0.0.0/22 -j 300 -c 1 -w 1 -o result.txt
```

## Output

```
Range   : 94.183.154.16/28
Network : 94.183.154.16   Broadcast: 94.183.154.31
Hosts   : 94.183.154.17 - 94.183.154.30  (14)
Output  : pingscan_94-183-154-16_28_20260823-104231.txt
-------------------------------------------
  ✅ 94.183.154.17    UP
  ✅ 94.183.154.18    UP
  ❌ 94.183.154.19    DOWN
  ✅ 94.183.154.20    UP
  ❌ 94.183.154.21    DOWN
  ✅ 94.183.154.22    UP
  ❌ 94.183.154.23    DOWN
  ✅ 94.183.154.24    UP
  ✅ 94.183.154.25    UP
  ✅ 94.183.154.26    UP
  ❌ 94.183.154.27    DOWN
  ❌ 94.183.154.28    DOWN
  ❌ 94.183.154.29    DOWN
  ❌ 94.183.154.30    DOWN
-------------------------------------------
UP: 7    DOWN: 7    TOTAL: 14
saved -> pingscan_94-183-154-16_28_20260823-104231.txt
```

And the saved file:

```
# ping scan 94.183.154.16/28  -  2026-08-23 10:42:31
# usable hosts: 94.183.154.17 - 94.183.154.30
✅ 94.183.154.17    UP
✅ 94.183.154.18    UP
❌ 94.183.154.19    DOWN
...

# UP: 7  DOWN: 7  TOTAL: 14
```

The marks are emoji, not terminal color codes, so they stay green and red everywhere — terminal, Telegram, a pasted snippet, a text editor.

## Notes

- Results are printed in address order even though the pings run in parallel.
- An address showing ❌ is not necessarily dead: many hosts and firewalls simply drop ICMP.
- Very large ranges (`/16` and wider) mean tens of thousands of pings — raise `-j` and expect it to take a while.

## License

MIT
