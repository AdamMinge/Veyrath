# GDScript linter and formatter, used by tools/lint.sh.
FROM python:3.14.11-slim-trixie
# gdtoolkit stores a parser cache in $HOME, which must be writable for any user.
ENV HOME=/tmp
RUN pip install --no-cache-dir --root-user-action=ignore gdtoolkit==4.8.0
