{ pkgs, ... }:

let
  edgeTts = pkgs.python3Packages.toPythonApplication pkgs.python3Packages.edge-tts;

  worker = pkgs.writeShellApplication {
    name = "clip-tts-worker";
    runtimeInputs = [
      pkgs.wl-clipboard
      pkgs.python3
      edgeTts
      pkgs.mpv-unwrapped
      pkgs.libnotify
    ];
    text = ''
      voice="en-US-AvaNeural"
      rate="-15%"

      text="$(
        { wl-paste --no-newline --type text 2>/dev/null || true; } \
          | python3 -c '
      import re, sys

      text = re.sub(r"[ \t]*\r?\n[ \t]*", "\n", sys.stdin.read())
      text = re.sub(r"([A-Za-z])-\n([a-z])", r"\1\2", text)
      text = re.sub(r"(?<!\n)\n(?!\n|(?:[-*•]|\d+[.)])\s)", " ", text)
      text = re.sub(r"[ \t]+", " ", text)
      sys.stdout.write(text.strip())
      '
      )"

      if [ -z "$text" ]; then
        notify-send -a clip-tts -u low clip-tts "Clipboard has no text."
        exit 1
      fi

      # Unbuffer stdout for streaming; mpv-unwrapped skips injected scripts and GPU wrappers.
      if ! printf '%s' "$text" \
        | PYTHONUNBUFFERED=1 edge-tts --voice "$voice" --rate="$rate" --file - \
        | mpv --no-config --no-video --no-terminal --really-quiet --af='lavfi=[volume=6dB,alimiter=limit=0.95]' --audio-client-name=clip-tts -; then
        notify-send -a clip-tts -u low clip-tts "TTS failed (see: journalctl --user -u clip-tts)"
        exit 1
      fi
    '';
  };

  clip-tts = pkgs.writeShellApplication {
    name = "clip-tts";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      if systemctl --user is-active --quiet clip-tts.service; then
        exec systemctl --user stop clip-tts.service
      fi
      exec systemd-run --user --unit=clip-tts --collect --quiet "${worker}/bin/clip-tts-worker"
    '';
  };
in
{
  home.packages = [ clip-tts ];
}
