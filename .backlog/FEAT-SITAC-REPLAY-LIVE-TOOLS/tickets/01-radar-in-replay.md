# 01 — The radar in the replay

Status: ✅ done — website-2026#344 (01-10) and VMCT#1537 (11), deployed 2026-12-20
Type: feature
Repository: `VEAF/website-2026`

- The radar toggle (`RadarToggle`) and `CampaignScopeLayer` work in the replay player, fed by the recorded frame at the replay clock: speed vector with its minute marks, trail, label (data block), leader line, and the radar settings (vector seconds, trail, magnetic bearings, low-fuel threshold).
- The trail is built from the past frames, so it is right after a seek, not only after playing.
- Pause keeps the picture; seeking redraws it at the new time.
