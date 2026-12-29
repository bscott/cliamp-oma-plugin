import QtTest
import "../Model.js" as Model

TestCase {
  name: "CliampStatus"

  function parse(data) {
    return Model.parseStatus(JSON.stringify(data))
  }

  function test_statusFormats() {
    var track = { title: "Song", artist: "Artist", album: "Album", path: "song.ogg" }
    var legacy = parse({
      ok: true, state: "playing", position: 12.5, duration: 180.25, track: track,
      index: 0, total: 4, playlist: "Mix", shuffle: true, repeat: "All", volume: -6
    })
    var current = parse({
      player: { state: "playing", position: 12.5, duration: 180.25 },
      track: track,
      queue: { index: 0, length: 4, source: "Mix", shuffle: true, repeat: "all" },
      settings: { volume: -6 }
    })
    compare(legacy, {
      ok: true, playbackState: "playing", position: 12.5, duration: 180.25,
      title: "Song", artist: "Artist", album: "Album", path: "song.ogg", isStream: false,
      trackIndex: 0, trackTotal: 4, playlist: "Mix", shuffle: true, repeat: "all", volumeDb: -6
    })
    compare(current, legacy)
  }

  function test_remoteTrackWithDuration() {
    var status = parse({
      player: { state: "paused", duration: 123.5, detached: true },
      track: { title: "Playing", stream: true, duration: 123 },
      queue: { current: { title: "Queued" }, index: 2, length: 5 }
    })
    verify(status.ok)
    compare(status.playbackState, "paused")
    compare(status.title, "Playing")
    compare(status.duration, 123.5)
    verify(!status.isStream)
  }

  function test_durationFromTrack() {
    var legacy = parse({
      ok: true, state: "playing", track: { stream: true, duration_secs: 123 }
    })
    var status = parse({
      player: { state: "playing", duration: 0 },
      track: { stream: true, duration: 123 }
    })
    compare(status.duration, 123)
    verify(!status.isStream)
    compare(legacy, status)
  }

  function test_legacyRemoteTrackWithDuration() {
    var status = parse({
      ok: true, state: "paused", duration: 123.5,
      track: { stream: true, duration_secs: 123 }
    })
    compare(status.duration, 123.5)
    verify(!status.isStream)
  }

  function test_liveStream() {
    var legacy = parse({
      ok: true, state: "playing",
      track: { title: "Radio", stream: true, realtime: true, duration_secs: 123 }
    })
    var status = parse({
      player: { state: "playing", duration: 0 },
      track: { title: "Radio", stream: true, live: true, duration: 123 }
    })
    verify(status.ok)
    verify(status.isStream)
    compare(status.duration, 0)
    compare(legacy, status)
  }

  function test_stoppedWithQueue() {
    var status = parse({
      player: { state: "stopped" }, track: null,
      queue: { index: 0, length: 1, current: { title: "Queued" } }
    })
    verify(status.ok)
    compare(status.title, "")
    compare(status.trackTotal, 1)
  }

  function test_invalidStatus() {
    verify(!Model.parseStatus("").ok)
    verify(!Model.parseStatus("{").ok)
    verify(!parse(null).ok)
    verify(!parse({}).ok)
    verify(!parse({ player: {} }).ok)
    verify(!parse({ player: { state: "" } }).ok)
    verify(!parse({ ok: false, player: { state: "playing" } }).ok)
    compare(parse({ error: "offline", player: { state: "playing" } }).error, "offline")
  }
}
