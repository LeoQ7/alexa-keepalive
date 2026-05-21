#!/usr/bin/env bash
set -euo pipefail

APP_DIR="${ALEXA_KEEPALIVE_HOME:-$HOME/Library/Application Support/alexa-keepalive}"
CONFIG_FILE="${ALEXA_KEEPALIVE_CONFIG:-$APP_DIR/config}"

if [[ -r "$CONFIG_FILE" ]]; then
  # The config file is created by install.sh and is owned by the current user.
  # shellcheck disable=SC1090
  source "$CONFIG_FILE"
fi

MODE="${ALEXA_KEEPALIVE_MODE:-tone}"
DURATION="${ALEXA_KEEPALIVE_DURATION:-1.0}"
FREQUENCY="${ALEXA_KEEPALIVE_FREQUENCY:-20}"
AMPLITUDE="${ALEXA_KEEPALIVE_AMPLITUDE:-0.001}"
VOLUME="${ALEXA_KEEPALIVE_VOLUME:-1}"
AUDIO_FILE="${ALEXA_KEEPALIVE_AUDIO_FILE:-$APP_DIR/keepalive-${MODE}-${DURATION}-${FREQUENCY}-${AMPLITUDE}.wav}"
GENERATE_ONLY="0"

if [[ "${1:-}" == "--generate-only" ]]; then
  GENERATE_ONLY="1"
fi

if ! [[ "$VOLUME" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
  VOLUME="1"
fi

generate_wav() {
  local output_file="$1"

  /usr/bin/perl -e '
    use strict;
    use warnings;

    my ($mode, $duration, $frequency, $amplitude, $output_file) = @ARGV;

    $mode = "silence" unless defined $mode && ($mode eq "silence" || $mode eq "tone");
    $duration = 1.0 unless defined $duration && $duration =~ /\A\d+(?:\.\d+)?\z/ && $duration > 0 && $duration <= 10;
    $frequency = 18500 unless defined $frequency && $frequency =~ /\A\d+(?:\.\d+)?\z/ && $frequency > 0;
    $amplitude = 0.001 unless defined $amplitude && $amplitude =~ /\A\d+(?:\.\d+)?\z/ && $amplitude >= 0 && $amplitude <= 1;
    $amplitude = 0 if $mode eq "silence";

    my $sample_rate = 44100;
    my $channels = 1;
    my $bits_per_sample = 16;
    my $bytes_per_sample = $bits_per_sample / 8;
    my $frames = int($sample_rate * $duration);
    my $data_size = $frames * $channels * $bytes_per_sample;
    my $byte_rate = $sample_rate * $channels * $bytes_per_sample;
    my $block_align = $channels * $bytes_per_sample;
    my $pi = 4 * atan2(1, 1);

    open my $fh, ">:raw", $output_file or die "cannot write $output_file: $!\n";
    print {$fh} "RIFF";
    print {$fh} pack("V", 36 + $data_size);
    print {$fh} "WAVE";
    print {$fh} "fmt ";
    print {$fh} pack("VvvVVvv", 16, 1, $channels, $sample_rate, $byte_rate, $block_align, $bits_per_sample);
    print {$fh} "data";
    print {$fh} pack("V", $data_size);

    for my $i (0 .. $frames - 1) {
      my $sample = 0;
      if ($mode eq "tone") {
        $sample = int(32767 * $amplitude * sin(2 * $pi * $frequency * $i / $sample_rate));
      }
      print {$fh} pack("v", $sample & 0xffff);
    }
    close $fh or die "cannot close $output_file: $!\n";
  ' "$MODE" "$DURATION" "$FREQUENCY" "$AMPLITUDE" "$output_file"
}

if [[ ! -r "$AUDIO_FILE" ]]; then
  /bin/mkdir -p "$APP_DIR"
  if [[ -x /usr/bin/perl ]]; then
    generate_wav "$AUDIO_FILE"
  else
    AUDIO_FILE="/System/Library/Sounds/Pop.aiff"
    VOLUME="0"
  fi
fi

if [[ "$GENERATE_ONLY" == "1" ]]; then
  exit 0
fi

exec /usr/bin/afplay -v "$VOLUME" "$AUDIO_FILE"
