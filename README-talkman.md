# Lumia 950 (talkman), LineageOS 23.2

Device tree for the Microsoft Lumia 950 (MSM8992, two Cortex-A57 and four
Cortex-A53 cores) running LineageOS 23.2 (Android 16).
It is a fork of the cityman (Lumia 950 XL) Android 16 port, adapted to the 950
and built on the Android4Lumia950 talkman tree.

## Sources

Local manifest `lineageos-23/talkman_a16_manifest.xml` of
[`talkman-manifests`](https://github.com/PrzemekWolw/talkman-manifests), branch
`lineage-23.2-talkman`. Build `lineage_talkman-bp4a-userdebug`.

| Path | Repository | Branch |
|---|---|---|
| `device/msft/talkman` | PrzemekWolw/android_device_msft_talkman | `lineage-23.2-talkman` |
| `kernel/mmo/msm8994` | PrzemekWolw/android_kernel_mmo_msm8994 | `lineage-23.2-talkman` |
| `vendor/msft/talkman` | PrzemekWolw/android_vendor_msft_talkman | `lineage-23.2-talkman` |
| `packages/apps/TalkmanParts` | PrzemekWolw/android_packages_apps_TalkmanParts | `lineage-23.2-talkman` |
| `vendor/talkman-iris` | PrzemekWolw/talkman-iris | `lineage-23.2-talkman` |

The kernel `Image.gz-dtb` carries the talkman (950) and cityman (950 XL) DTBs;
the LK picks talkman by chip id. The kernel repository keeps its
`android_kernel_mmo_msm8994` name.

## Hardware choices

- Device name `talkman`: `androidboot.hardware=talkman`, `init.talkman.rc`,
  HAL modules `sensors.talkman`, `lights.talkman`, `thermal.talkman`.
- CPU: six cores. `boot_cpus=0-3` starts the A53 cluster, then
  `init.talkman.power.sh` sets the A57 policy and brings cpu4-5 online.
  `configs/thermal-engine-talkman.conf` holds the CPU, GPU and board
  thermal steps (first conservative set, not measured on the phone).
- Display: dual DSI WQHD AMOLED ("duke"); the 950 XL uses a different panel.
- Touch, audio (talkman ACDB and ADSP) and the sensors HAL are the defaults
  of this tree.
- Rear camera: IMX230 with the bullhead ISP stack, the rotated-sensor
  library, the IMX230 chromatix set and the Hill flash and actuator libraries;
  front camera: VS6955 (`camera-sensors/vs6955`, mount angle 270). Details in
  `camera-sensors/`.
- RIL: `libtalkman_ds_target`, `libtalkman_ril_init`, `talkman-uim-bootstrap`
  and `talkman-ims-profile` from `kernel/mmo/msm8994/tools/talkman-ril`, with
  the preloads in `init.talkman.rc`. They come from the 950 XL bring-up; on the
  950 the modem boots and the IMEI is read, calls and data are not tested. See
  the README there.
- Firmware comes from the vendor tree (`vendor/msft/talkman`); the modem loads
  from the modem partition written by the installer.

## Install

With [`installer-talkman-a16`](https://github.com/PrzemekWolw/installer-talkman-a16):
it installs TWRP, the bootloader (lk2nd, `bootchain/`) and the zip. Wipe data when coming from another ROM (different signing keys).

## Status on the Lumia 950

Booted and tested on a Lumia 950 on 2026-12-06: boot, touch, audio, Wi-Fi,
rear and front camera (also in Arco), flashlight, modem start and IMEI.
Not tested: SIM, calls, mobile data, VoLTE, NFC.

Iris unlock does not work yet. Built with `TALKMAN_CAMERA_IRIS=true` and the
private `0C086101.dcc`, the iris camera is probed (id `0x861` at CCI `0x6c`),
the face service registers with FaceService and opens camera id 2, but no MIPI
packet reaches CSID3 (`msm_csid_release: csid 3 ... pkts 0`) and the enrollment
ends with `HW_UNAVAILABLE`. The release zip is built without it.

## Double tap to wake

The Synaptics touch firmware (build id 0x2000CA, the image Windows
ships with `WakeupGestureSupported=1`) has the F12 wakeup gesture. The
kernel driver (`synaptics_i2c_rmi4`, branch `dt2w` of the kernel) exposes
`/sys/devices/soc.0/f9923000.i2c/i2c-1/1-004b/wake_gesture`; the QTI power
HAL writes 1/0 there (`qtipower` `tap_to_wake_node`) when "Double tap to
wake" is toggled (`config_supportDoubleTapWake`). With the option on, the
screen-off path keeps the touch controller powered in gesture mode and a
double tap sends `KEY_WAKEUP`. `config_proximityCheckOnWake` (lineage-sdk)
offers the proximity check against wake-ups in a pocket. With always-on
display the panel does not power down, so the touch keeps reporting and
SystemUI handles the double tap itself; the firmware gesture is armed only
when the panel is fully off. Not yet confirmed with a real double tap on
the phone.

## Performance profiles

Settings > Battery > Performance profile, and the "Performance" Quick
Settings tile (add it from the tile editor), choose between three profiles;
the choice survives reboots and Battery Saver uses power save while it is
on:

- **Power save**: the two A57 cores offline, the A53 cores up to 1.25 GHz.
- **Balanced** (default): both A57 cores, up to 1.44 GHz.
- **Performance**: all six cores with no profile limit; thermal-engine
  still sets the A57 maximum and throttles from 72 °C.

The power HAL holds each profile as a perfd lock, so core_ctl, perfd and
thermal-engine keep working together. The page and the tile come from the
device app `TalkmanParts`
(`PrzemekWolw/android_packages_apps_TalkmanParts`), since LineageOS 23 has no
performance profiles of its own. Details and opcodes: `power/README.md`.

## Rear flash

The rear LEDs hang off the "Hill" flash IC on CCI master 0 (8-bit 0x60, ID
0x16), not off PMI8994. With a kernel that has the Hill nodes, `libflash_hill`
(`camera-sensors/hill-flash`) gives the camera preflash, flash and video torch,
and the flashlight tile uses the kernel's device tree sequence.
`TALKMAN_CAMERA_FLASH=false` leaves the flash out. Verified on the
phone (flashlight and camera flash); details in `camera-sensors/hill-flash/README.md`.

## VoLTE

VoLTE runs on phh's userspace IMS stack (`krazey/ims` in
`packages/apps/PhhIms`, built when the project is synced): SIP registration
with USIM AKA and IPsec over the IMS APN that rild brings up, AMR-NB/WB over
RTP, call audio through the normal audio path (Telecom uses
MODE_IN_COMMUNICATION for IMS calls). Three platform pieces make it work:

- `talkman-ims-profile` sets the modem's `ims` profile (IPv4 from the Windows
  firmware) to IPv4v6, or rild refuses the IPv6 IMS APN;
- the radio wrapper reports the registered PLMN (MCC/MNC from OPERATOR) and
  drops empty address entries of failed data calls;
- the Iliad (222-50) CarrierConfig entry turns VoLTE on; SMS and
  supplementary services stay on CS.

Verified on a 950 XL with Iliad on 2026-11-07 with the same pieces loaded at
runtime: registration, an outgoing call with two-way audio, SMS sent over CS
while registered. Not verified yet: the 950, incoming calls, other carriers,
long calls, LTE to 3G/2G handover. No video calling, no Wi-Fi calling (the
3.10 kernel lacks XFRM interfaces and IPv6 VTI).

## Updates from the Updater app

The LineageOS Updater (Settings > System > Updater) takes the builds from
`lineage.updater.uri` in `product.prop`: `talkman.json` in the `ota` branch of
this repository, read through `raw.githubusercontent.com`. The LineageOS 23
Updater does not follow redirects for this list, so a
`releases/latest/download/...` address cannot work here. The download of the
zip follows the release asset redirect.

What the install needs on the phone:

- `/cache/recovery`: the cache partition is `/metadata` on this ROM, so
  `init.talkman.rc` puts a tmpfs on `/cache` and binds `/metadata/recovery` on
  `/cache/recovery`, where RecoverySystem and uncrypt write the block map and
  the recovery reads it from the cache partition;
- a recovery in the `recovery` partition that installs Android 16 zips from the
  block map: the Android 16 TWRP. The installer writes it there; the official
  installer wrote an older TWRP that cannot run A16 zips;
- an LK that starts the recovery on a reboot to recovery. The official LK does
  not.

The zip replaces the official LK and the old TWRP with the ones in
`bootchain/` when it finds exactly those files (see `bootchain/README.md`), so
a phone gets them with the first zip that has this, flashed from TWRP. Updates
from the app work from the next build on.

Release steps, after the zip and `SHA256SUMS` are attached to the release:

```bash
tools/updater-json.py lineage-23.2-<date>-UNOFFICIAL-talkman.zip \
    --tag lineage-23.2-<date>-talkman -o talkman.json
git switch ota            # orphan branch that holds only talkman.json
cp /path/to/talkman.json . && git commit -am "ota: <date>" && git push
```

The Updater offers a build whose `datetime` (`ro.build.date.utc` of the build
in the zip) is newer than the running one, with `type` UNOFFICIAL and
`os_sdk_level` 36. `raw.githubusercontent.com` caches the file for 5 minutes.

## Credits

This ROM builds on the work of others:

- **Android4Lumia950** (djokcho, EpicLPer, j0sh1x and the community): the
  talkman device, vendor and kernel trees, the installer, TWRP and the
  `firmware-microsoft-talkman` files this ROM ships.
- **Lorenzo Giannoccaro** (giannoccarol): the cityman (Lumia 950 XL) Android
  16 port this tree is forked from, including the camera, iris, RIL, VoLTE,
  power and updater work.
- **lk2nd** (`msm8916-mainline/lk2nd`, Stephan Gerhold and contributors)
  and the lk2nd fork `giannoccarol/lk2nd-cityman` (branch `cityman`, `3394d965`,
  target `lk1st-msm8994`): the LK in `bootchain/`. The Updater part follows the LineageOS Updater
  (`packages/apps/Updater`) and its API v2 list format.
- **archienz** (`archienz/android_device_msft_talkman`,
  `archienz/android_kernel_mmo_msm8994`): rear camera measurements on the
  Lumia 950 (CSI lane map `0x0423`, 24 MHz MCLK, CCI layout), used on the
  talkman camera branch.
- **EpicLPer** (Android4Lumia950 kernel, talkman): the TAS2552/TAS2553
  speaker amplifier driver and the Quaternary MI2S wiring the talkman audio
  uses (mmo kernel `e4d0c025066`, `9bd1bb032d4`, `22039ccd1ea`,
  `5b52570b88d`).
- **shadowofleaf96** (`shadowofleaf96/android_device_msft_talkman`,
  `shadowofleaf96/android_kernel_msft_talkman`): the talkman audio
  bring-up this tree's audio is ported from. Mixer paths, speaker and call
  routing, BT SCO and DMIC paths, the 16-bit input profiles, disabled
  speaker protection and the Bluetooth Audio HAL come from his device tree
  (`1900285`, `d76d600`, `ffc26fd`, `2e678be`, `f70ecd0`, `83955b9`,
  `02ece9d`, `9a5933d`, `6616a8a`, `e3a93a0`, `431558e`); the talkman Q6
  MI2S node, the removed WCD9330 speaker supplies and the ASM topology
  fallback in the mmo kernel follow his kernel (`efb1ebf`, `1a51144`), as
  do the MSM8994 eMMC clock rates (`4bc7ab2`), the sensor and NFC includes
  for talkman (`cd01dc9`, `386e7a0`; the sensor buses themselves are
  EpicLPer's `7d96420fc1e`) and the nq-nci resume fix (`628c06f`).
- **Google/LGE** (bullhead) and **Huawei/Google** (angler): the power
  script and its interactive tuning come from bullhead; the A57 bring-up
  order (`boot_cpus=0-3`, A57 policy before cpu5) follows angler's stock OPM7
  script as kept in `derveror/android_device_huawei_angler` (`7fc8940`), and
  `thermal-engine-angler.conf` is the reference for the talkman CPU
  thermal limits.
- **EpicLPer** (Android4Lumia950 talkman, `f1e32adfeb3` on
  `lineage-18.1-talkman-power`): the `libqti-perfd-client` stub that lets
  thermal-engine start, also used by shadowofleaf96 (`67c6195`).
- **LineageOS OnePlus 2** (`LineageOS/android_device_oneplus_oneplus2`
  `8e47d59`, `LineageOS/android_kernel_oneplus_msm8994` lineage-17.1):
  the same MSM8994 bring-up and the core_ctl settings evaluated for
  talkman.
- **mukul2259** and **_undead** (LineageOS 20 for OnePlus 2,
  `mukul2259/experimental_device_oneplus_oneplus2` `6cdfa90`,
  `LineageOS-OP2`): the core_ctl, HMP scheduler, CPU bandwidth, GPU,
  retention, HWC, ART and log properties, and the `perfd` setup.
  **davigamer987** (`davigamer987/vendor_oneplus_oneplus2`
  `1abfce3`): the OnePlus 2 `perfd` blobs.
- **LineageOS** and **TheMuppets**: the base and the reference vendor blobs.
- **LineageOS-UL** (`LineageOS-UL/android` and its forks): the no-eBPF,
  cgroup v1 freezer and legacy fixes that let Android run on a 3.10 kernel,
  and the msm8994 display HAL.
- **ximi-libra-test** (`ximi-libra-test/android_device_xiaomi_libra`
  `lineage-20-rev`, backslashxx, rik0612c and contributors): the MSM8992
  LineageOS 20 tree whose layout this tree follows (qcom-caf HALs,
  Bluetooth profile properties, APCF off, `vendor.rild.libpath`, ELF
  prebuilts) and the wpa_supplicant format patch kept in
  `talkman-manifests`.
- **Android4Lumia950 `lineage-21.0` kernel** (j0sh1x, with backports by
  Yaroslav Zviezda/acroreiser, Derek and mukul2259): the eBPF, cgroup,
  PSI and fscrypt backports and the kernel version spoof the kernel is
  based on.
- **WOA-Project/SynapticsTouch** (Bingxing Wang and the LumiaWoA authors):
  the F12 CTRL20 gesture sequence and the DATA4 double tap code used by the
  kernel double tap to wake; the timing (350 ms, 3 mm) comes from Microsoft's
  Windows driver package.
  **Synaptics DSX 2.5** of the Nexus 6P kernel
  (`Android4Lumia950/angler-1`) and the OnePlus 2 S3320 driver
  (`LineageOS/android_kernel_oneplus_msm8994`, `lineage-18.0`) for the
  register offsets and the suspend/resume handling;
  `LineageOS/android_device_oneplus_oneplus2` as the reference for the
  Android side.
- **hraj9258** (Himanshu Raj, `hraj9258/android_device_msft_talkman`
  `lineage-18.1-talkman`, `hraj9258/android_kernel_mmo_msm8994`
  `talkman-cam-clean`): the Hill flash of the Lumia 950, its register map
  and operating points, `flash_lib_hill.c` (built here as `libflash_hill`)
  and the kernel flash driver changes (`bb9466c`); the rear chromatix, AF
  and actuator tuning in `camera-sensors/rear-tuning`.
- **Pierre-Hugues Husson** (phhusson, `phhusson/ims`) for the IMS stack and
  **krazey** (`krazey/ims`) for its LineageOS 23 fork used for VoLTE; its
  audio submodules come from **amikhasenko** (rnnoise) and **ewan-xu** (AEC3).
