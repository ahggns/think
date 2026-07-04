import random
import time

import pyautogui

pyautogui.FAILSAFE = False


def jiggle():
    x, y = pyautogui.position()
    dx, dy = random.choice([-1, 1]), random.choice([-1, 1])
    pyautogui.moveTo(x + dx, y + dy, duration=0)
    time.sleep(0.1)
    pyautogui.moveTo(x, y, duration=0)


def run(min_minutes: float, max_minutes: float, on_jiggle=None):
    while True:
        interval = random.uniform(min_minutes * 60, max_minutes * 60)
        time.sleep(interval)
        jiggle()
        if on_jiggle:
            on_jiggle()
