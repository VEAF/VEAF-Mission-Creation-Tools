# FIX-CAMPAIGN-CONVOY-SPEED — supply convoys get their own speed, both go faster

Status: ✅ done

Flight check: on the Campagne server, after the mission is rebuilt with the new scripts — `dcs.log` gives each convoy's speed at its departure (`supply convoy [...]: N km of road to [...], about M min at 70 km/h`), and a supply convoy covers its road in about the time announced.

## Why

On 2026-12-07 Rex found the convoys of the campaign "Bouclier de l'Oronte" too slow.
The server's `dcs.log` shows they held the speed they were given, 40 km/h (`assault_speed`), but on long roads: Kilis → Jisr al-Shughur, 158 km, 244 min; Bassel → Jisr al-Shughur, 78 km, 125 min.
The speed, not the convoy, was the limit; and supply and assault convoys shared it.

David decided the same day: supply convoys at 70 km/h, assaults at 55 km/h, two separate settings.

## What changes

- New `dynamic` setting `supply_speed`, default **70** km/h: the speed of a supply convoy (`kind = "supply"`, the vehicles a delivery pays for).
- `assault_speed` goes from 40 to **55** km/h.
- `veafCampaign.convoySpeed(kind)` gives a convoy its speed; every place that read `assault_speed` now reads it:
  - the speed of the waypoints at the spawn (`sendConvoy`, `sendSupplyConvoy`);
  - the expected time on the road and the retirement delay (`planConvoyTime`), logged at the departure;
  - the ETA of a road delivery in the SITAC block (`veafCampaignLogistics.deliveryPhase`).
- The tools accept `supply_speed` in `campaign.yaml` (`dynamic_settings.py`).
- No default file changes: neither `src/defaults/campaign-folder-persistent/campaign.yaml` nor `mission.yaml` sets a convoy speed, and no generator writes one; the runtime default is the one place it lives.

## What DCS does above a vehicle's top speed

Not measured in game (out of scope of this lot).
The repository's unit database (`dcsUnits.yaml`, `veaf-units.yaml`) carries no speed, so the road top speed of the assault armour cannot be read here; the DCS schema names the field (`speedMax`, m/s) but holds no values.
What is expected, to be confirmed: a ground group keeps its column, so it drives at the ordered speed capped by its slowest vehicle.
An assault mixes tanks, IFVs and trucks; at 55 km/h some of the heavier types may be the limit, and the log's "about N min" is then optimistic.
The retirement delay keeps half as much time again as expected, which covers a convoy a little slower than ordered.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [Supply and assault convoy speeds](tickets/01-supply-and-assault-speeds.md) | ✅ |
