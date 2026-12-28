"""Processo da janela de voz. Só abre a entrada durante uma captura solicitada."""
import json
from pathlib import Path
import sys

import sounddevice as sd
import vosk


def ouvir(modelo):
    taxa = int(sd.query_devices(kind='input')['default_samplerate'])
    reconhecedor = vosk.KaldiRecognizer(modelo, taxa)
    partes = []

    def receber(audio, frames, instante, status):
        if reconhecedor.AcceptWaveform(bytes(audio)):
            partes.append(json.loads(reconhecedor.Result())['text'])

    with sd.RawInputStream(samplerate=taxa, channels=1, dtype='int16', callback=receber):
        if sys.stdin.readline().strip() != 'soltar':
            return ''
    partes.append(json.loads(reconhecedor.FinalResult())['text'])
    return ' '.join(partes).strip()


if __name__ == '__main__':
    vosk.SetLogLevel(-1)
    modelo = vosk.Model(str(Path(__file__).resolve().parent / 'dados' / 'vosk-model-small-pt-0.3'))
    print('pronto', flush=True)
    for linha in sys.stdin:
        if linha.strip() != 'ouvir':
            break
        print(ouvir(modelo), flush=True)
