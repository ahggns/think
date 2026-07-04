import time

import click

from .think import run


@click.command()
@click.option("--min", "min_minutes", default=3.0, show_default=True,
              metavar="MINUTES", help="Minimum interval between jiggles.")
@click.option("--max", "max_minutes", default=5.0, show_default=True,
              metavar="MINUTES", help="Maximum interval between jiggles.")
@click.option("--quiet", is_flag=True, help="Suppress output.")
def cli(min_minutes, max_minutes, quiet):
    """Keep the computer awake by subtly moving the mouse."""
    if min_minutes <= 0 or max_minutes <= 0 or min_minutes > max_minutes:
        raise click.UsageError("--min must be positive and less than or equal to --max")

    if not quiet:
        click.echo(f"think: running (interval {min_minutes}–{max_minutes} min). Ctrl-C to stop.")

    def on_jiggle():
        if not quiet:
            click.echo(f"think: jiggled at {time.strftime('%H:%M:%S')}")

    try:
        run(min_minutes, max_minutes, on_jiggle=on_jiggle)
    except click.exceptions.Abort:
        if not quiet:
            click.echo("\nthink: stopped.")
