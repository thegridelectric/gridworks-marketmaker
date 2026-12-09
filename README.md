# gridworks-marketmaker

The MarketMaker runs a market at one node of the grid and states its
prices. The one deployed today is a stopgap for the Keene constraint
market in ISO New England: at the top of every hour it publishes the
cleared price for the hour's `rt60gate5` slot (real-time energy, 60-minute
slots, gate closing 5 minutes before the slot), as the registered GNode
`hw1.isone.me.versant.keene`. LeafTransactiveNodes clear their dispatch
contracts against that price, and the journal keeps it as the settled
price series.

The price is ISO-NE's current 5-minute real-time locational marginal
price at Keene Rd (location 43790), fetched a few seconds before the
hour, plus the delivery price for the hour under the tariff the market
declares, Versant Rate A-1, read from the `residential.tou.tariff`
word's Versant instance (`src/gwmm/tariff.py` is the reader). The price
is stated in its parts: the LMP's energy, congestion and loss, and
delivery under the named tariff. If ISO-NE does not answer in time the
maker publishes the last price it published and raises a `Critical`
glitch.

The maker receives bids and drops them. The ack that makes a bid a
contract, the market book and the clearing are the full maker's job.

## What it speaks

Two Sema words, from the versioned vocabulary of JSON-Schema contracts
for GridWorks boundaries, canonical at
[`thegridelectric/sema`](https://github.com/thegridelectric/sema):
`latest.price` and `glitch`, listed in `src/gwmm/sema_seed_request.yaml`.
Both go out as broadcasts on the maker's publish exchange:

```
rjb.<maker-alias-lrh>.mm.latest-price
rjb.<maker-alias-lrh>.mm.glitch
```

An MQTT-native subscriber hears the price as
`rjb/<maker-alias-lrh>/mm/latest-price`.

## Running

```
cp template.env .env     # fill in the broker and the ISO-NE account
uv sync --all-groups
uv run gwmm show         # the price the maker would publish for the open slot
uv run gwmm rabbit       # run the maker
./ci.sh                  # what CI runs: lint, types, tests
```

The broker test needs `GWMM_TEST_RABBIT_URL` (the dev broker's `d1__1`
vhost) and self-skips without it. `scripts/regen_sema_snapshot.sh`
regenerates the vendored Sema snapshot under `src/gwmm/sema` from a
sibling `../sema` checkout; never edit the snapshot by hand. The seed has
no `staging` block, so the snapshot is published-only; `check_staging.py`
in the snapshot fails `./ci.sh` on any staging word and on a seed that
changed since the build. `service/`
has the systemd unit and the shell aliases a box login uses.

## The image

`Dockerfile` builds the maker as a container: the locked environment, the
`gwmm` entry point and the dev-universe identity, nothing about where it
runs. Every push builds it for amd64 and arm64, each platform on its own
runner, and pushes it to `ghcr.io/thegridelectric/gwmm` tagged
`<YYYYMMDD>__<short sha>` (`20261126__93933ef`, the commit's UTC date
and its first seven hex); a push to `main` also moves `latest`. A
branch's image is what an experiment pins before the branch merges. Pin
the dated tag; the full commit sha is inside the image as the label
`org.opencontainers.image.revision`. The dev-universe identity is
inside the image at `/mm/g.node.gt.json`, which `GWMM_G_NODE_PATH` already
names, so a `d1` run sets nothing for identity; another universe mounts
its own g.node.gt file and points `GWMM_G_NODE_PATH` at it. The other
settings are the same `GWMM_*` variables as `template.env`.

```
podman run --rm --env-file .env ghcr.io/thegridelectric/gwmm:20261126__93933ef
```
