
---

# 📘 Documentation: MediaMTX + Socat RTSP Forwarding Setup

## 🧩 System Overview

| Device             | Role                              | OS                                | Specs             |
| ------------------ | --------------------------------- | --------------------------------- | ----------------- |
| **Raspberry Pi 5** | **Local Port Forwarding (Socat)** | Ubuntu 24.04.3 LTS (Noble Numbat) | 4 Cores, 16GB RAM |
| **KVM-4 Server**   | **MediaMTX Streaming Server**     | Ubuntu 24.04.3 LTS (Noble Numbat) | 4 Cores, 16GB RAM |

---

## 🎯 Objective

Allow **multiple local RTSP cameras** (each using port 554) on the **LAN** to be accessed **remotely via unique public ports** using the Raspberry Pi as a **lightweight forwarding bridge** to the **MediaMTX cloud server**.

---

## 🏗️ Architecture

```text
[Cameras on Local LAN]
 ├── Camera 1 (192.168.1.23:554)
 └── Camera 2 (192.168.1.5:554)
          │
          ▼
[Raspberry Pi 5]
 ├── Forwards 192.168.1.23:554 → 8764
 └── Forwards 192.168.1.5:554 → 8765
          │
          ▼
[Cloud Server (KVM-4)]
 └── MediaMTX listens and publishes streams via:
       - RTSP (8554)
       - RTMP (1935)
       - HLS (8888)
       - WebRTC (8889)
       - API (9997)
```

---

## 🧱 1. Raspberry Pi 5 (Local Forwarding Node)

**Project Path:**
`~/projects/socat-docker`

### Folder Structure

```bash
.
├── docker-compose.yml
└── socat-scripts/
    └── start-socat.sh
```

### `docker-compose.yml`

```yaml
services:
  socat:
    image: alpine/socat
    container_name: socat-multi
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./socat-scripts:/scripts
    entrypoint: sh
    command: /scripts/start-socat.sh
```

### `socat-scripts/start-socat.sh`

```bash
#!/bin/sh

echo "Starting socat forwards..."

# Forward Camera 1
echo "Forwarding 8764 -> 192.168.1.23:554"
socat tcp-listen:8764,fork,reuseaddr tcp:192.168.1.23:554 &

# Forward Camera 2
echo "Forwarding 8765 -> 192.168.1.5:554"
socat tcp-listen:8765,fork,reuseaddr tcp:192.168.1.5:554 &

wait
```

### Start the service

```bash
cd ~/projects/socat-docker
docker compose up -d
```

✅ **Verification**

```bash
sudo netstat -tulnp | grep 876
# Should show ports 8764 and 8765 open
```

---

## 🌐 2. MediaMTX Cloud Server (KVM-4)

**Project Path:**
`~/projects/mediamtx`

### Folder Structure

```bash
.
├── docker-compose.yml
├── mediamtx.yml
└── recordings/
```

### `docker-compose.yml`

```yaml
services:
  mediamtx:
    image: bluenviron/mediamtx:latest
    container_name: mediamtx-server
    restart: always
    ports:
      - "8554:8554"        # RTSP
      - "1935:1935"        # RTMP
      - "8888:8888"        # HLS
      - "8889:8889"        # WebRTC / WHIP
      - "8189:8189/udp"    # WebRTC ICE/UDP
      - "8890:8890/udp"    # SRT
      - "9997:9997"        # API
      - "9998:9998"        # Metrics
    volumes:
      - ./mediamtx.yml:/mediamtx.yml:ro
      - ./recordings:/recordings
```

---

## 📄 3. `mediamtx.yml` (Empty Template Placeholder)

You can fill this file later with your streaming configuration (RTSP paths, auth, API, etc.).
Here’s a **clean, ready-to-edit placeholder:**

```yaml
logLevel: info
logDestinations:
- stdout
logFile: mediamtx.log
sysLogPrefix: mediamtx
readTimeout: 10s
writeTimeout: 10s
writeQueueSize: 512
udpMaxPayloadSize: 1472
runOnConnect: null
runOnConnectRestart: false
runOnDisconnect: null
authMethod: internal
authInternalUsers:
- user: any
  pass: null
  ips: []
  permissions:
  - action: publish
    path: null
  - action: read
    path: null
  - action: playback
    path: null
- user: admin
  pass: admin
  ips: []
  permissions:
  - action: api
  - action: metrics
  - action: pprof
authHTTPAddress: null
authHTTPExclude:
- action: api
- action: metrics
- action: pprof
authJWTJWKS: null
authJWTJWKSFingerprint: null
authJWTClaimKey: mediamtx_permissions
authJWTExclude: []
authJWTInHTTPQuery: true
api: true
apiAddress: 0.0.0.0:9997
apiEncryption: false
apiServerKey: server.key
apiServerCert: server.crt
apiAllowOrigin: '*'
apiTrustedProxies: []
metrics: false
metricsAddress: :9998
metricsEncryption: false
metricsServerKey: server.key
metricsServerCert: server.crt
metricsAllowOrigin: '*'
metricsTrustedProxies: []
pprof: false
pprofAddress: :9999
pprofEncryption: false
pprofServerKey: server.key
pprofServerCert: server.crt
pprofAllowOrigin: '*'
pprofTrustedProxies: []
playback: false
playbackAddress: :9996
playbackEncryption: false
playbackServerKey: server.key
playbackServerCert: server.crt
playbackAllowOrigin: '*'
playbackTrustedProxies: []
rtsp: true
rtspTransports:
- udp
- multicast
- tcp
rtspEncryption: 'no'
rtspAddress: :8554
rtspsAddress: :8322
rtpAddress: :8000
rtcpAddress: :8001
multicastIPRange: 224.1.0.0/16
multicastRTPPort: 8002
multicastRTCPPort: 8003
srtpAddress: :8004
srtcpAddress: :8005
multicastSRTPPort: 8006
multicastSRTCPPort: 8007
rtspServerKey: server.key
rtspServerCert: server.crt
rtspAuthMethods:
- basic
rtmp: true
rtmpAddress: :1935
rtmpEncryption: 'no'
rtmpsAddress: :1936
rtmpServerKey: server.key
rtmpServerCert: server.crt
hls: true
hlsAddress: :8888
hlsEncryption: false
hlsServerKey: server.key
hlsServerCert: server.crt
hlsAllowOrigin: '*'
hlsTrustedProxies: []
hlsAlwaysRemux: false
hlsVariant: lowLatency
hlsSegmentCount: 7
hlsSegmentDuration: 1s
hlsPartDuration: 200ms
hlsSegmentMaxSize: 50M
hlsDirectory: ''
hlsMuxerCloseAfter: 60s
webrtc: true
webrtcAddress: :8889
webrtcEncryption: false
webrtcServerKey: server.key
webrtcServerCert: server.crt
webrtcAllowOrigin: '*'
webrtcTrustedProxies: []
webrtcLocalUDPAddress: :8189
webrtcLocalTCPAddress: ''
webrtcIPsFromInterfaces: true
webrtcIPsFromInterfacesList: []
webrtcAdditionalHosts:
- 72.60.221.158
webrtcICEServers2:
- url: stun:stun.l.google.com:19302
webrtcHandshakeTimeout: 10s
webrtcTrackGatherTimeout: 2s
webrtcSTUNGatherTimeout: 5s
srt: true
srtAddress: :8890
pathDefaults:
  source: publisher
  sourceFingerprint: null
  sourceOnDemand: false
  sourceOnDemandStartTimeout: 10s
  sourceOnDemandCloseAfter: 10s
  maxReaders: 0
  srtReadPassphrase: null
  fallback: null
  useAbsoluteTimestamp: false
  record: false
  recordPath: ./recordings/%path/%Y-%m-%d_%H-%M-%S-%f
  recordFormat: fmp4
  recordPartDuration: 1s
  recordMaxPartSize: 50M
  recordSegmentDuration: 1h
  recordDeleteAfter: 1d
  overridePublisher: true
  srtPublishPassphrase: null
  rtspTransport: automatic
  rtspAnyPort: false
  rtspRangeType: null
  rtspRangeStart: null
  rtpSDP: null
  sourceRedirect: null
  rpiCameraCamID: 0
  rpiCameraSecondary: false
  rpiCameraWidth: 1920
  rpiCameraHeight: 1080
  rpiCameraHFlip: false
  rpiCameraVFlip: false
  rpiCameraBrightness: 0
  rpiCameraContrast: 1
  rpiCameraSaturation: 1
  rpiCameraSharpness: 1
  rpiCameraExposure: normal
  rpiCameraAWB: auto
  rpiCameraAWBGains:
  - 0
  - 0
  rpiCameraDenoise: 'off'
  rpiCameraShutter: 0
  rpiCameraMetering: centre
  rpiCameraGain: 0
  rpiCameraEV: 0
  rpiCameraROI: null
  rpiCameraHDR: false
  rpiCameraTuningFile: null
  rpiCameraMode: null
  rpiCameraFPS: 30
  rpiCameraAfMode: continuous
  rpiCameraAfRange: normal
  rpiCameraAfSpeed: normal
  rpiCameraLensPosition: 0.0
  rpiCameraAfWindow: null
  rpiCameraFlickerPeriod: 0
  rpiCameraTextOverlayEnable: false
  rpiCameraTextOverlay: '%Y-%m-%d %H:%M:%S - MediaMTX'
  rpiCameraCodec: auto
  rpiCameraIDRPeriod: 60
  rpiCameraBitrate: 5000000
  rpiCameraHardwareH264Profile: main
  rpiCameraHardwareH264Level: '4.1'
  rpiCameraSoftwareH264Profile: baseline
  rpiCameraSoftwareH264Level: '4.1'
  rpiCameraMJPEGQuality: 60
  runOnInit: null
  runOnInitRestart: false
  runOnDemand: null
  runOnDemandRestart: false
  runOnDemandStartTimeout: 10s
  runOnDemandCloseAfter: 10s
  runOnUnDemand: null
  runOnReady: null
  runOnReadyRestart: false
  runOnNotReady: null
  runOnRead: null
  runOnReadRestart: false
  runOnUnread: null
  runOnRecordSegmentCreate: null
  runOnRecordSegmentComplete: null
paths:
  cam3:
    source: rtsp://admin:MMQLIH@122.175.53.180:8765/Streaming/Channels/101/
    rtspTransport: tcp
    sourceOnDemand: false
    runOnReadyRestart: true
  cam4:
    source: rtsp://admin:MMQLIH@122.175.53.180:8765/Streaming/Channels/201/
    rtspTransport: tcp
    sourceOnDemand: false
    runOnReadyRestart: true
  ezviz_sub:
    source: rtsp://admin:IFCSCL@122.175.53.180:8764/Streaming/Channels/201/
    rtspTransport: tcp
    sourceOnDemand: false
    runOnReadyRestart: true
  ezviz_main:
    source: rtsp://admin:IFCSCL@192.168.1.23:8764/Streaming/Channels/101
    rtspTransport: tcp
    sourceOnDemand: false
    runOnReadyRestart: true
  cam1:
    source: rtsp://admin:IFCSCL@122.175.53.180:8764/Streaming/Channels/101
    rtspTransport: tcp
    sourceOnDemand: false
    runOnReadyRestart: true
```



---

## 🚀 4. Deployment Steps Summary

### 🟢 Raspberry Pi (Forwarder)

```bash
cd ~/projects/socat-docker
chmod +x socat-scripts/start-socat.sh
docker compose up -d
```

### 🔵 Cloud Server (MediaMTX)

```bash
cd ~/projects/mediamtx
docker compose up -d
```

---

## 🧠 Notes & Best Practices

* Use **network_mode: host** on the Pi for best low-latency forwarding.
* Keep **ports unique per camera** (e.g., 8764, 8765, 8766...).
* To secure remote access, consider adding:

  * Nginx reverse proxy for TLS termination
  * MediaMTX authentication (`authUser`, `authPass`)
* Check logs using:

  ```bash
  docker logs -f mediamtx-server
  docker logs -f socat-multi
  ```

---
