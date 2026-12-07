# machine

Translation on the phone, for Android applications: one native library and
one Java class. No network, no service, no account: the application gives it
the files of a translation model and lines of text, and gets the lines back
in the other language.

| Item | Value |
|---|---|
| Library | `lib/arm64-v8a/libmachine.so` — 64-bit ARM, Android 9 and later (API 28) |
| Class | `java/io/github/shumtugle/machine/Machine.java` |
| Models | a source model, its shortlist and its vocabulary (int8, the format the library reads) |
| Licence | MIT for the bridge here; the library's components keep theirs (`NOTICE.txt`) |

## Using it

1. Copy `Machine.java` into the application's sources, in its own package
   `io.github.shumtugle.machine` (the library finds it by that name).
2. Put `libmachine.so` into the package under `lib/arm64-v8a/`.
3. Ship `NOTICE.txt` with the package (as an asset, for instance): the
   library's components ask for it.
4. Fetch a model and keep its files in the application's own folder.

```java
if (Machine.here()) {                                  // false on other processors and below Android 9
    long m = Machine.open("en", "ru", model, vocabulary, shortlist, 2);
    if (m == 0) { log(Machine.error()); return; }
    String[] out = Machine.turn(m, new String[] {"Hello, world!", "One more line."});
    Machine.close(m);
}
```

A model whose two languages keep separate vocabularies (Chinese, Japanese,
Korean into English, for instance) opens with both, the source's first:

```java
long m = Machine.openPair("zh", "en", model, sourceVocabulary, targetVocabulary, shortlist, 2);
```

`Machine.detect(text)` names the language a text is written in as a
two-letter code: `"de"` when the detector is sure, `"de?"` when it only
guesses, `""` when it cannot tell. A language with no model of its own into
the target is turned twice, through English: two models, two calls.

Every call blocks: keep it off the window's thread. `turn` takes a batch;
a batch is faster than the same lines one by one. A line may be a whole
paragraph: the library splits it into sentences itself.

## Building the library

On Linux, with the Android NDK r28c in `~/android-ndk-r28c`:

```sh
sudo apt install -y git patch cmake ninja-build unzip
git clone https://github.com/Shumtugle/machine && sh machine/build-arm64.sh
```

The script fetches the engine's sources at pinned revisions, applies the
patches that make them build for Android, builds `native/` with the NDK and
writes the library into `lib/arm64-v8a/`. About an hour on two cores. The
sum of the library in use is in `SUMS.txt`.

`native/` also builds on the desktop (Linux, a JDK) for trying the class
without a phone: `cmake -DKIT=<the engine's sources> native` and then
`System.load` the library it makes.
