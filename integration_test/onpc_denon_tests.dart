/*
 * Enhanced Music Controller
 * Copyright (C) 2019-2025 by Mikhail Kulesh
 *
 * This program is free software: you can redistribute it and/or modify it under the terms of the GNU
 * General Public License as published by the Free Software Foundation, either version 3 of the License,
 * or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without
 * even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details. You should have received a copy of the GNU General
 * Public License along with this program.
 */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onpc/constants/Strings.dart';
import 'package:onpc/utils/Pair.dart';
import 'package:onpc/views/AudioControlChannelLevelView.dart';

import 'onpc_test_utils.dart';

class OnpcDenonTests {
  static final String DENON_AVR = "Denon AVR";
  static final String FRIENDLY_NAME = "My Denon AVR";

  static Future<void> playFromUsb(final OnpcTestUtils tu) async {
    await tu.connect(FRIENDLY_NAME, DENON_AVR);
    await tu.openDrawerMenu("Main");
    await tu.stepDelaySec(OnpcTestUtils.NORMAL_DELAY);

    // Start playing shortcut1
    final String shortcut1 = "В.Высоцкий";
    final String shortcut1_artist = "Владимир Высоцкий и ансамбль 'Мелодия'";
    final String shortcut1_track = "Цыганский романс 'Кони привередливые'";
    await tu.playShortcut(shortcut1, shortcut1_artist);
    await tu.openTab("LISTEN", ensureAfter: () => find.text("Владимир Высоцкий"));
    expect(find.textContaining(shortcut1_artist), findsOneWidget);
    expect(find.textContaining(shortcut1_track), findsOneWidget);

    // Ensure Stereo mode
    await tu.swipeListeningMode("DIRECT", swipeLeft: true);
    await tu.findAndTap(() => find.text("STEREO"), delay: OnpcTestUtils.NORMAL_DELAY);

    // Navigate to USB
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));
    await tu.findAndTap(() => find.text("NET"));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Local Music"]);
    await tu.findAndTap(() => find.widgetWithText(ListTile, DENON_AVR), ensureAfter: () => find.byTooltip("Search"));

    // Search Accept
    final String artist1 = "Accept";
    await tu.openSearchDialog(0, artist1);

    // Add first albums to the queue
    final String album1 = "Metal Heart";
    await tu.findAndTap(() => find.widgetWithText(ListTile, artist1),
        ensureAfter: () => find.widgetWithText(ListTile, album1));
    await tu.contextMenu(album1, "Replace and play",
        checkItems: ["Play queue", "Replace and play", "Add", "Add and play", "Create shortcut"]);

    // Search and add second album to the queue
    final String artist2 = "Muse";
    final String album2 = "Absolution";
    await tu.openSearchDialog(1, album2);
    expect(find.text(artist1), findsNothing);
    expect(find.text(album1), findsNothing);
    await tu.contextMenu(album2, "Add");

    // Inspect queue
    await tu.findAndTap(() => find.byTooltip("Top Menu"), ensureAfter: () => find.text("Play Queue"));
    await tu.findAndTap(() => find.text("Play Queue"),
        ensureAfter: () => find.textContaining("Play Queue | items: 27"));

    // Inspect playing
    await tu.openTab("LISTEN", ensureAfter: () => find.text(artist1));
    expect(find.byTooltip("Play Queue"), findsOneWidget);
    expect(find.text(album1), findsExactly(2));
    expect(find.text("1/27"), findsOneWidget);

    // Play mode
    await tu.findAndTap(() => find.byTooltip("Random"), delay: OnpcTestUtils.NORMAL_DELAY);
    await tu.findAndTap(() => find.byTooltip("Repeat"), delay: OnpcTestUtils.NORMAL_DELAY);
    await tu.findAndTap(() => find.byTooltip("Repeat"), delay: OnpcTestUtils.NORMAL_DELAY);
    await tu.findAndTap(() => find.byTooltip("Repeat"), delay: OnpcTestUtils.NORMAL_DELAY);
    await tu.findAndTap(() => find.byTooltip("Random"), delay: OnpcTestUtils.NORMAL_DELAY);

    // Next track
    await tu.findAndTap(() => find.byTooltip("Track Up"), ensureAfter: () => find.text("Midnight Mover"));
    expect(find.text(artist1), findsOneWidget);
    expect(find.text(album1), findsOneWidget);
    expect(find.text("2/27"), findsOneWidget);

    // Pause
    await tu.ensureVisible(() => find.byTooltip("Pause"));
    await tu.findAndTap(() => find.byTooltip("Pause"), ensureAfter: () => find.byTooltip("Play"));
    expect(find.byTooltip("Pause"), findsNothing);
    await tu.findAndTap(() => find.byTooltip("Play"));

    // Stop
    await tu.findAndTap(() => find.byTooltip("Stop"));

    // Start from play queue
    await tu.findAndTap(() => find.byTooltip("Play Queue"),
        ensureAfter: () => find.textContaining("Play Queue | items: 27"));
    await tu.ensureVisibleInList(
        artist2, find.byType(ReorderableListView), () => find.text("Muse - Endlessly"), OnpcTestUtils.LIST_DRAG_OFFSET);
    await tu.findAndTap(() => find.text("Muse - Fury"));
    await tu.openTab("LISTEN", ensureAfter: () => find.text(artist2));
    expect(find.text("Fury"), findsOneWidget);
    expect(find.text(album2), findsOneWidget);
    expect(find.text("24/27"), findsOneWidget);

    // Audio info dialog
    await tu.ensureAvInfo("MP3 44.1 kHz", "Stereo");
  }

  static Future<void> audioControlMain(OnpcTestUtils tu) async {
    await _audioControl(tu, true);
  }

  static Future<void> _audioControl(OnpcTestUtils tu, bool mainZone) async {
    await tu.findAndTap(() => find.byTooltip(Strings.audio_control),
        ensureAfter: () => find.text(Strings.audio_control_current_zone));

    expect(find.byTooltip(Strings.audio_control_current_zone), findsOneWidget);
    expect(find.byTooltip(Strings.audio_control_all_zones), findsOneWidget);
    expect(find.byTooltip(Strings.audio_control_equalizer), findsNothing);
    expect(find.byTooltip(Strings.audio_control_channel_level), findsOneWidget);
    expect(find.byTooltip(Strings.audio_control_max_level), findsOneWidget);

    final AudioSliderParameters p = AudioSliderParameters();

    // Current zone
    final String zone = mainZone ? ": Main" : ": To Onkyo";
    expect(find.text(Strings.drawer_group_zone + zone), findsOneWidget);

    if (mainZone) {
      // Master volume
      p.name = Strings.master_volume + ":";
      p.initialValue = "0.0 (-80.0 dB)";
      p.initialValueStep = -10;
      p.secondValue = "8.0 (-72.0 dB)";
      p.secondValueStep = 15;
      p.buttonUp = "30.0";
      p.buttonUpValue = "8.5 (-71.5 dB)";
      p.buttonDown = "0";
      await tu.testAudioSlider(p);

      // Bass and Treble
      p.name = Strings.tone_bass + ":";
      p.initialValue = "-6";
      p.initialValueStep = -4;
      p.secondValue = "0";
      p.secondValueStep = 6;
      p.buttonUp = "6";
      p.buttonUpValue = "1";
      p.buttonDown = "-6";
      await tu.testAudioSlider(p);
      p.name = Strings.tone_treble + ":";
      p.secondValue = "3";
      p.secondValueStep = 9;
      p.buttonUpValue = "4";
      await tu.testAudioSlider(p);
    } else {
      expect(find.textContaining(Strings.tone_bass), findsNothing);
      expect(find.textContaining(Strings.tone_treble), findsNothing);
    }

    // Balance
    p.name = Strings.audio_balance + ":";
    p.initialValue = "-12";
    p.initialValueStep = -4;
    p.secondValue = "0";
    p.secondValueStep = 12;
    p.buttonUp = "12";
    p.buttonUpValue = "1";
    p.buttonDown = "-12";
    await tu.testAudioSlider(p);

    // All zones
    await tu.findAndTap(() => find.byTooltip(Strings.audio_control_all_zones),
        ensureAfter: () => find.text(Strings.audio_control_all_zones));

    expect(find.text(Strings.master_volume), findsOneWidget);
    expect(find.textContaining("Main:"), findsOneWidget);
    expect(find.textContaining("To Onkyo:"), findsOneWidget);

    // master volume
    p.name = "Main:";
    p.initialValue = "0.0 (-80.0 dB)";
    p.initialValueStep = -10;
    p.secondValue = "8.0 (-72.0 dB)";
    p.secondValueStep = 15;
    p.buttonUp = "30.0";
    p.buttonUpValue = "8.5 (-71.5 dB)";
    p.buttonDown = "0";
    await tu.testAudioSlider(p);

    if (!mainZone) {
      p.name = "To Onkyo:";
      p.initialValue = "0 (-80.0 dB)";
      p.initialValueStep = -22;
      p.secondValue = "50 (-30.0 dB)";
      p.secondValueStep = 51;
      p.buttonUp = "60";
      p.buttonUpValue = "51 (-29.0 dB)";
      p.buttonDown = "0";
      await tu.testAudioSlider(p);
    }

    // Channel level
    await tu.findAndTap(() => find.byTooltip(Strings.audio_control_channel_level),
        ensureAfter: () => find.text(Strings.audio_control_channel_level));
    expect(find.text("Front"), findsOneWidget);
    expect(find.text("Center"), findsOneWidget);
    AudioControlChannelLevelView.LABELS.forEach((label) => expect(find.text(label), findsOneWidget));
    expect(find.text(Strings.action_default.toUpperCase()), findsOneWidget);

    // Maximum level
    await tu.findAndTap(() => find.byTooltip(Strings.audio_control_max_level),
        ensureAfter: () => find.text(Strings.audio_control_max_level));
    expect(find.text(Strings.master_volume_max), findsOneWidget);
    expect(find.textContaining("Main:"), findsOneWidget);
    expect(find.textContaining("To Onkyo:"), findsOneWidget);

    await tu.findAndTap(() => find.text("OK"));
  }

  static Future<void> playFromQueue(OnpcTestUtils tu) async {
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));

    // Navigate to play queue
    await tu.findAndTap(() => find.text("NET"));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Play Queue"]);
    expect(find.text("Play Queue | items: 27"), findsOneWidget);

    // Get initial list
    List<Pair<String, String>> list = tu.getListContent();
    tu.log("Initial list: " + list.toString());

    // Start playing first item
    final String toPlay = "Accept - Metal Heart";
    assert(list.elementAt(1).item1.contains("media_item_music.svg"));
    assert(list.elementAt(1).item2 == toPlay);
    await tu.findAndTap(() => find.text(list.elementAt(1).item2));
    await tu.waitMediaItemPlaying(toPlay);

    // Reorder list
    final String toReorder = "Accept - Too High To Get It Right";
    await tu.reopenTabs("LISTEN", "MEDIA", workaroundOnMobil: true);
    await tu.dragReorderableItem(toReorder, Offset(0, -600), dragIndex: 2);
    await tu.stepDelaySec(OnpcTestUtils.NORMAL_DELAY);
    list = tu.getListContent();
    assert(list.elementAt(1).item1.contains("media_item_music.svg"));
    assert(list.elementAt(1).item2 == toReorder);

    // Remove item
    final String toDelete = "Accept - Up To The Limit";
    expect(find.text(toDelete), findsOneWidget);
    await tu.contextMenu(toDelete, "Remove item",
        checkItems: ["Play queue", "Remove item", "Remove all", "Create shortcut"],
        ensureAfter: () => find.text("Play Queue | items: 26"));
    await tu.stepDelaySec(OnpcTestUtils.NORMAL_DELAY);
    expect(find.text(toDelete), findsNothing);

    // Remove all
    final String emptyQueue = "Play Queue | items: 0";
    final String toDeleteAll = "Accept - Dogs On Leads";
    expect(find.text(toDeleteAll), findsOneWidget);
    await tu.contextMenu(toDeleteAll, "Remove all",
        checkItems: ["Play queue", "Remove item", "Remove all", "Create shortcut"],
        ensureAfter: () => find.text(emptyQueue));
    await tu.stepDelaySec(OnpcTestUtils.NORMAL_DELAY);

    await tu.findAndTap(() => find.text(emptyQueue), ensureAfter: () => find.textContaining("HEOS MUSIC | items:"));
    await tu.openTab("LISTEN", ensureAfter: () => find.text("---/---"));
  }

  static Future<void> testHeosFavorites(OnpcTestUtils tu) async {
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));

    // Navigate to Favorites
    final String favorite = "PureRock.US (Metal)";
    await tu.findAndTap(() => find.text("NET"));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Favorite"]);
    expect(find.textContaining("Favorite | items:"), findsOneWidget);
    await tu.findAndTap(() => find.text(favorite));
    await tu.waitMediaItemPlaying(favorite);
    await tu.stepDelaySec(OnpcTestUtils.SHORT_DELAY);

    final String shortcut = "Flow";

    // Start playing
    await tu.playShortcut(shortcut, "Favorite");
    expect(find.text(shortcut), findsOneWidget);

    // Remove from HEOS
    await tu.contextMenu(shortcut, "Remove from HEOS Favorites", checkItems: [
      "Play queue",
      "Replace and play",
      "Add",
      "Add and play",
      "Remove from HEOS Favorites",
      "Create shortcut"
    ]);
    await tu.ensureDeleted(() => find.text(shortcut));
    expect(find.text(shortcut), findsNothing);

    // Add to HEOS again
    await tu.reopenTabs("LISTEN", "MEDIA", workaroundOnMobil: true);
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Deezer", "Flow"]);
    await tu.ensureVisible(() => find.text("Flow | items: 1"));
    await tu.contextMenu(shortcut, "Add to HEOS Favorites", checkItems: [
      "Play queue",
      "Replace and play",
      "Add",
      "Add and play",
      "Add to HEOS Favorites",
      "Create shortcut"
    ]);

    // Check that item is added
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Favorite"]);
    expect(find.text(shortcut), findsOneWidget);
  }

  static Future<void> playFromDeezer(OnpcTestUtils tu) async {
    // Play from Deezer favourites
    final String toPlay = "Don't You Believe a Stranger";
    await tu.reopenTabs("LISTEN", "MEDIA", workaroundOnMobil: true);
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Deezer", "My Playlists", "Favourite tracks"]);
    await tu.ensureVisible(() => find.textContaining("Favourite tracks | items: "));
    expect(find.text(toPlay), findsOneWidget);
    await tu.findAndTap(() => find.text(toPlay));
    await tu.waitMediaItemPlaying(toPlay);

    // Audio info
    await tu.openTab("LISTEN", ensureAfter: () => find.text("STEREO"));
    await tu.ensureAvInfo("FLAC 44.1 kHz", "Stereo");
  }

  static Future<void> hideEmptyItems(OnpcTestUtils tu) async {
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));

    // Search artist
    final String artist = "Muse";
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Deezer"]);
    await tu.openSearchDialog(0, artist, ensureTarget: false);
    await tu.reopenTabs("LISTEN", "MEDIA");

    // Filter artist
    await tu.findAndTap(() => find.byTooltip(Strings.medialist_filter));
    await tu.setText(1, 0, artist);
    await tu.stepDelayMs();
    await tu.scrollListToTop(find.byType(ListView));

    // Get initial number of items
    final List<Pair<String, String>> list1 = tu.getListContent();
    final int count1 = list1.where((item) => item.item2 == artist).length;
    expect(find.widgetWithText(ListTile, artist), findsNWidgets(count1));

    // Hide empty items
    await tu.contextMenu(artist, Strings.medialist_hide_empty_items, waitFor: true, num: count1 + 1, idx: count1 - 1);
    await tu.stepDelayMs();
    await tu.ensureVisible(() => find.byTooltip(Strings.medialist_filter));

    // Get final number of items
    final List<Pair<String, String>> list2 = tu.getListContent();
    final int count2 = list2.where((item) => item.item2 == artist).length;
    tu.log("Initial number of items: " + count1.toString());
    tu.log("Final number of items: " + count2.toString());
    expect(count2 < count1, true);
  }

  static Future<void> playFromDAB(final OnpcTestUtils tu) async {
    final String shortcut = "BOB! on DAB";

    // Start playing
    await tu.playShortcut(shortcut, "TUNER", ensureItem: "ENERGY on FM", ensureTop: "DAB", waitPlaying: "BOB!");

    // Check station data
    await tu.openTab("LISTEN", ensureAfter: () => find.text("STEREO"));
    expect(find.byTooltip("Sets tuning frequency wrap-around up"), findsOneWidget);
    expect(find.byTooltip("Sets tuning frequency wrap-around down"), findsOneWidget);
    expect(find.byTooltip("Sets preset wrap-around up"), findsOneWidget);
    expect(find.byTooltip("Sets preset wrap-around down"), findsOneWidget);
    await tu.ensureVisible(() => find.text("5C:178.352MHz"));
    expect(find.text("BOB!"), findsOneWidget);
    expect(find.text("RADIO BOB!"), findsOneWidget);
    await tu.ensureAvInfo("AAC", "Stereo");

    // Change station by preset
    await tu.findAndTap(() => find.byTooltip("Sets preset wrap-around up"), ensureAfter: () => find.text("ROLAND"));
    expect(find.text("RADIO ROLAND"), findsOneWidget);
    await tu.stepDelayMs();

    // Seek station
    await tu.findAndTap(() => find.byTooltip("Sets tuning frequency wrap-around up"),
        ensureAfter: () => find.text("5D:180.064MHz"));
    expect(find.text("ROCK ANTENNE"), findsOneWidget);
    await tu.stepDelayMs();

    // Change station by list
    final String station = "OLDIEANT";
    await tu.openTab("MEDIA", ensureAfter: () => find.textContaining(station));
    await tu.findAndTap(() => find.textContaining(station));
    await tu.waitMediaItemPlaying(station);
    await tu.openTab("LISTEN", ensureAfter: () => find.text("STEREO"));
    expect(find.text(station), findsOneWidget);
    expect(find.textContaining("OLDIE ANT"), findsOneWidget);
  }

  static Future<void> changeListeningModes(OnpcTestUtils tu) async {
    final String input = "FLAC 44.1 kHz";
    await tu.changeListeningMode(input, Strings.listening_mode_pure_direct, false);
    await tu.changeListeningMode(input, Strings.listening_mode_mode_01, false); // Direct
    await tu.changeListeningMode(input, Strings.listening_mode_mode_00, true); // Stereo
  }

  static Future<void> changeDeviceSettings(OnpcTestUtils tu) async {
    // New friendly name
    await tu.openTab("DEVICE", ensureAfter: () => find.byTooltip("Change friendly name"));
    await tu.changeFriendlyName("New Player Name");

    // Restore friendly name
    await tu.openTab("LISTEN", ensureAfter: () => find.text("STEREO"), swipeLeft: true);
    await tu.openTab("DEVICE", ensureAfter: () => find.byTooltip("Change friendly name"), swipeRight: true);
    await tu.changeFriendlyName(DENON_AVR);

    // Rename dimmer level
    final String DIM_NAME = "Super-Bright";
    await tu.contextMenu("Bright", "Edit");
    await tu.setText(2, 1, DIM_NAME);
    await tu.findAndTap(() => find.text("OK"));
    expect(find.text(DIM_NAME), findsOneWidget);

    // Restore dimmer level name
    await tu.reopenTabs("SHORTCUTS", "DEVICE", workaroundOnMobil: true);
    await tu.contextMenu(DIM_NAME, "Edit");
    await tu.findAndTap(() => find.byTooltip("Delete"));
    await tu.findAndTap(() => find.text("OK"));
    expect(find.text(DIM_NAME), findsNothing);
    expect(find.text("Bright"), findsOneWidget);
  }

  static Future<void> allZoneStereo(OnpcTestUtils tu) async {
    final String lm1 = Strings.listening_mode_pure_direct.toUpperCase();
    final String lm2 = Strings.listening_mode_all_zone_stereo.toUpperCase();
    final String artist = "Metallica";
    final String album = "Reload";
    final String zone = "To Onkyo";

    // Set listening mode
    await tu.openTab("LISTEN", swipeLeft: true, ensureAfter: () => find.text(lm1));
    await tu.tester.drag(find.text(lm1), Offset(-200, 0), warnIfMissed: false);
    await tu.stepDelayMs();
    await tu.findAndTap(() => find.text(lm2));
    // Start playing in Zone2
    await tu.openDrawerMenu(zone, ensureAfter: () => find.text(DENON_AVR + "/" + zone));
    await tu.stepDelaySec(OnpcTestUtils.NORMAL_DELAY);
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));
    await tu.findAndTap(() => find.text("NET"));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Local Music"]);
    await tu.findAndTap(() => find.widgetWithText(ListTile, DENON_AVR), ensureAfter: () => find.byTooltip("Search"));
    await tu.openSearchDialog(1, album);
    await tu.contextMenu(album, "Replace and play",
        checkItems: ["Play queue", "Replace and play", "Add", "Add and play", "Create shortcut"]);
    // Check that playing started
    await tu.openTab("LISTEN", swipeLeft: true, ensureAfter: () => find.text(lm2));
    await tu.findAndTap(() => find.text(artist), waitFor: true);
    expect(find.text(album), findsOneWidget);
    await _audioControl(tu, false);
  }

  static Future<void> createPlayList(OnpcTestUtils tu) async {
    final String playlist = "0 - My test playlist";
    final String playlist1 = "0 - My test playlist1";
    final String artist = "Ayo";
    final String album = "Joyful";
    final String song1 = "Without You";
    final String song2 = "Letter By Letter";
    final String items = "items: 12";

    // Start playing
    await tu.openTab("MEDIA", ensureAfter: () => find.text("NET"));
    await tu.findAndTap(() => find.text("NET"));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Local Music"]);
    await tu.findAndTap(() => find.widgetWithText(ListTile, DENON_AVR), ensureAfter: () => find.byTooltip("Search"));
    await tu.openSearchDialog(1, album);
    await tu.contextMenu(album, "Replace and play",
        checkItems: ["Play queue", "Replace and play", "Add", "Add and play", "Create shortcut"]);

    // Check queue state
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Play Queue"]);
    await tu.ensureVisible(() => find.text(artist + " - " + song1));
    expect(find.byTooltip(Strings.medialist_filter), findsOneWidget);
    expect(find.byTooltip(Strings.playlist_save_queue_as), findsOneWidget);
    expect(find.text("Play Queue | " + items), findsOneWidget);
    await tu.findAndTap(() => find.text(artist + " - " + song1), waitFor: true);

    // Create playlist
    await tu.findAndTap(() => find.byTooltip(Strings.playlist_save_queue_as), waitFor: true);
    expect(find.text(Strings.playlist_save_queue_as), findsOneWidget);
    await tu.setText(1, 0, playlist);
    await tu.findAndTap(() => find.text("OK"));
    await tu.ensureVisible(() => find.text(Strings.playlist_created));

    // Check playlist state
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Play List"]);
    await tu.ensureVisible(() => find.text(playlist));
    expect(find.byTooltip(Strings.medialist_filter), findsOneWidget);
    expect(find.byTooltip(Strings.playlist_save_queue_as), findsNothing);
    await tu.findAndTap(() => find.text(playlist), waitFor: true);
    await tu.findAndTap(() => find.text(artist + " - " + song2), waitFor: true);
    await tu.findAndTap(() => find.text(playlist + " | " + items), waitFor: true);
    await tu.ensureVisible(() => find.text(playlist));

    // Rename playlist
    await tu.contextMenu(playlist, "Rename playlist", checkItems: [
      "Play queue",
      "Replace and play",
      "Add",
      "Add and play",
      "Rename playlist",
      "Delete playlist",
      "Create shortcut"
    ]);
    await tu.setText(1, 0, playlist1);
    await tu.findAndTap(() => find.text("OK"));
    await tu.reopenTabs("LISTEN", "MEDIA", workaroundOnMobil: true);
    await tu.findAndTap(() => find.text(playlist1), waitFor: true);
    await tu.findAndTap(() => find.text(artist + " - " + song1), waitFor: true);
    await tu.findAndTap(() => find.text(playlist1 + " | " + items), waitFor: true);
    await tu.ensureVisible(() => find.text(playlist1));

    // Delete playlist
    await tu.contextMenu(playlist1, "Delete playlist", checkItems: [
      "Play queue",
      "Replace and play",
      "Add",
      "Add and play",
      "Rename playlist",
      "Delete playlist",
      "Create shortcut"
    ]);
    await tu.ensureDeleted(() => find.text(playlist1));
    await tu.navigateToMedia([OnpcTestUtils.TOP_LAYER, "Play List"]);
    await tu.ensureVisible(() => find.textContaining("Play List | items"));
    expect(find.text(playlist), findsNothing);
    expect(find.text(playlist1), findsNothing);
  }
}
