"""Offline command-line interface for KokoroMac."""
import argparse
import os
import sys
import tempfile
from pathlib import Path

LANGUAGES = {
    'a': ('American English', 'af_heart'),
    'b': ('British English', 'bf_emma'),
    'e': ('Spanish', 'ef_dora'),
    'f': ('French', 'ff_siwis'),
    'h': ('Hindi', 'hf_alpha'),
    'i': ('Italian', 'if_sara'),
    'j': ('Japanese', 'jf_alpha'),
    'p': ('Brazilian Portuguese', 'pf_dora'),
    'z': ('Mandarin Chinese', 'zf_001'),
}
ALIASES = {
    'en': 'a', 'english': 'a', 'en-us': 'a', 'en_us': 'a',
    'en-gb': 'b', 'en_gb': 'b', 'british': 'b',
    'es': 'e', 'spanish': 'e', 'fr': 'f', 'french': 'f',
    'hi': 'h', 'hindi': 'h', 'it': 'i', 'italian': 'i',
    'ja': 'j', 'japanese': 'j', 'pt': 'p', 'pt-br': 'p',
    'portuguese': 'p', 'zh': 'z', 'chinese': 'z', 'mandarin': 'z',
}


def language_code(value):
    code = ALIASES.get(value.lower(), value.lower())
    if code not in LANGUAGES:
        raise argparse.ArgumentTypeError('unknown language; use --help to see supported languages')
    return code


def positive_speed(value):
    try:
        speed = float(value)
        if not 0.5 <= speed <= 1.5:
            raise ValueError
        return speed
    except ValueError:
        raise argparse.ArgumentTypeError('speed must be between 0.5 and 1.5')


def parser():
    p = argparse.ArgumentParser(
        prog='KokoroMac',
        description='Generate speech locally using the installed Kokoro model.',
        epilog=('Languages: a/en (American English, default), b/en-gb (British English), '
                'e/es (Spanish), f/fr (French), h/hi (Hindi), i/it (Italian), '
                'j/ja (Japanese), p/pt-br (Brazilian Portuguese), z/zh (Mandarin). '
                'Japanese requires additional Misaki language dependencies. '
                'Use --list-speakers to see cached voices.'))
    p.add_argument('-s', '--speaker', help='voice ID, e.g. af_heart or bf_emma')
    p.add_argument('-l', '--lang', type=language_code, default=None,
                   help='language code or name (default: American English)')
    p.add_argument('-c', '--content', help='text to synthesize')
    p.add_argument('-o', '--output', default='output.wav', help='output WAV path (default: output.wav)')
    p.add_argument('--speed', type=positive_speed, default=1.0, help='speech speed, 0.5–1.5 (default: 1.0)')
    p.add_argument('--force', action='store_true', help='replace an existing output file')
    p.add_argument('--list-speakers', action='store_true', help='list locally cached voices')
    p.add_argument('text', nargs='?', help='text to synthesize (quote text containing spaces)')
    return p


def main():
    p = parser()
    args = p.parse_args()
    if args.content is not None and args.text is not None:
        p.error('provide text either with --content or as the final argument, not both')
    if not args.list_speakers and not (args.content or args.text or '').strip():
        p.error('text is required: use --content or provide a final argument')
    output = Path(args.output).expanduser()
    if not args.list_speakers and output.exists() and not args.force:
        p.error(f'output already exists: {output} (use --force to replace it)')
    if not args.list_speakers and not output.parent.is_dir():
        p.error(f'output directory does not exist: {output.parent}')

    os.environ['HF_HOME'] = str(Path.home() / '.KokoroMac' / 'Cache')
    os.environ['HF_HUB_OFFLINE'] = '1'
    os.environ['TRANSFORMERS_OFFLINE'] = '1'
    os.environ['PATH'] = '/opt/homebrew/bin:/usr/local/bin:' + os.environ.get('PATH', '')
    try:
        from huggingface_hub import snapshot_download
        snapshots = {}
        for code, repo in (('default', 'hexgrad/Kokoro-82M'), ('z', 'hexgrad/Kokoro-82M-v1.1-zh')):
            try:
                snapshots[code] = Path(snapshot_download(
                    repo_id=repo, local_files_only=True,
                    allow_patterns=['config.json', '*.pth', 'voices/*.pt'] if code == 'z' else None))
            except Exception:
                if code == 'default':
                    raise
        voices_by_model = {code: sorted(path.stem for path in (snapshot / 'voices').glob('*.pt') if path.is_file())
                           for code, snapshot in snapshots.items()}
        if args.list_speakers:
            for code, (name, _) in LANGUAGES.items():
                print(f'{name} ({code}): ' + ', '.join(v for v in voices_by_model.get('z' if code == 'z' else 'default', []) if v.startswith(code)))
            return 0
        lang = args.lang or ('z' if args.speaker and args.speaker.startswith('z') else 'b' if args.speaker and args.speaker.startswith('b') else 'a')
        voices = voices_by_model.get('z' if lang == 'z' else 'default', [])
        speaker = args.speaker or LANGUAGES[lang][1]
        if speaker not in voices:
            p.error(f'speaker {speaker!r} is not available locally; use --list-speakers')
        if not speaker.startswith(lang):
            p.error(f'speaker {speaker!r} does not match language {LANGUAGES[lang][0]}')
        from kokoro import KPipeline
        import numpy as np
        import soundfile as sf
        repo_id = 'hexgrad/Kokoro-82M-v1.1-zh' if lang == 'z' else 'hexgrad/Kokoro-82M'
        if lang == 'z':
            english = KPipeline(lang_code='a', repo_id=repo_id, model=False)
            pipeline = KPipeline(lang_code='z', repo_id=repo_id, en_callable=lambda text: next(english(text)).phonemes)
        else:
            pipeline = KPipeline(lang_code=lang, repo_id=repo_id)
        chunks = [result.audio.numpy() for result in pipeline(args.content or args.text, voice=speaker, speed=args.speed)
                  if result.audio is not None]
        if not chunks:
            raise RuntimeError('no audio was generated for the supplied text')
        temp_path = None
        try:
            with tempfile.NamedTemporaryFile(prefix='.kokoromac-', suffix='.wav', dir=output.parent, delete=False) as temp:
                temp_path = Path(temp.name)
            sf.write(str(temp_path), np.concatenate(chunks), 24000, subtype='PCM_16')
            if args.force:
                os.replace(temp_path, output)
            else:
                os.link(temp_path, output)
                temp_path.unlink()
            temp_path = None
        finally:
            if temp_path is not None:
                temp_path.unlink(missing_ok=True)
        print(f'Saved: {output}')
        return 0
    except Exception as exc:
        print(f'KokoroMac: {exc}', file=sys.stderr)
        if isinstance(exc, ImportError) and args.lang in ('j', 'z'):
            print(f'Install the optional dependency misaki[{"ja" if args.lang == "j" else "zh"}] in the selected KokoroMac environment.', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
