"""Rebuild the six static UI boards and the 12 gallery spreads into a separate folder."""
from ui import home, DIR
from board import battle, album, victory
from extras import leaderboard, manual, preview
from folio import in_book

if __name__ == '__main__':
    if any(p.is_file() for p in DIR.rglob('*')):
        raise SystemExit(f'请先另存上次的重排稿，再运行：{DIR}')
    for draw_board in (home, battle, album, victory, leaderboard, manual, preview, in_book):
        draw_board()
    print(DIR)
