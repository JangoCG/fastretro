# Attachment processing with Hotcell

Fast Retro uses Rails 8.2 alpha at Fizzy’s pinned revision
`439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7`,
and Hotcell 0.6.0, matching Fizzy's Hotcell release. Rails configuration defaults stay
at 8.1, as in Fizzy. The Excel exporter also uses a locked upstream commit because
the released caxlsx 4.5.0 requires Marcel 1 and Rails 8.2 requires Marcel 2.

By default the app processes images locally with libvips. Set `HOTCELL_ROOT`
to isolate attachment processing in a separate worker. The app passes file
descriptors over Unix sockets. If the configured worker is unavailable,
processing reports a transient error and never falls back to local processing.

## Development

On macOS, run the cell as a native process: file descriptors cannot cross Docker's
Linux VM boundary. Install libvips with `brew install vips`, then run:

```sh
BUNDLE_GEMFILE=hotcell/Gemfile bundle install
foreman start -f Procfile.hotcell.dev
```

The development processes use a short socket path under `/tmp` per checkout.
The ordinary `bin/dev` uses local processing.

## Verification

```sh
BUNDLE_GEMFILE=hotcell/Gemfile bundle install
hotcell/bin/test
bin/ci
```

The Hotcell test starts a real native cell and checks metadata extraction, image
conversion, permanent rejection of invalid images, and failure without local fallback
when the socket is unavailable. It also runs the private download authorization and
immediate-variant tests with Hotcell enabled, including account isolation and blocked proxy routes. It needs libvips. CI runs it on Linux as well.

## Optional container setup

Build the worker from the same revision as the app and keep the Hotcell
versions in both lockfiles aligned. Linux requires `kernel.yama.ptrace_scope`
of at least 1. Start one worker per host that processes attachments.

```sh
docker build -t fastretro-hotcell ./hotcell
docker run -d --name fastretro-hotcell --network none --read-only \
  --cap-drop ALL --security-opt no-new-privileges --user 10001:10001 \
  --cpus 2 --memory 2g --memory-swap 2g --pids-limit 512 \
  --tmpfs /tmp:rw,nosuid,nodev,noexec,size=512m \
  -v hotcell-active-storage:/run/hotcell/cell fastretro-hotcell
```

Keep application secrets and database volumes out of the worker. Add the
following flags to the web container and any separate job container.

```sh
--group-add 10001 -e HOTCELL_ROOT=/run/hotcell -e HOTCELL_GROUP=10001 \
  -v hotcell-active-storage:/run/hotcell/active_storage
```

## Health and monitoring

`GET /hotcellz` is public and answers only `OK` or `FAIL`, with status 200 or 503.
It checks the supervisor's control socket without taking a worker.
`GET /hotcellz/test` requires staff authentication and exercises the work socket too,
including descriptor reopening. Run that diagnostic after changing the deployment.

Permanently unreadable variants
return HTTP 422; transient job failures retry through the client gem's policy.
Immediate variants from form uploads report a permanent failure without failing
the completed save or skipping later variants. Permanent failures are discarded
by the variant jobs; transient failures remain retryable.

## Fizzy source mapping

The integration follows Fizzy at `a56e6f485` (2026-12-20).

| Fizzy reference | Fast Retro implementation |
| --- | --- |
| `[fizzy] saas/hotcell/{Dockerfile,config.rb,operations/active_storage.rb}` | corresponding files under `hotcell/` |
| `[fizzy] saas/lib/fizzy/saas/cell.rb` | `lib/fastretro/cell.rb`, registration in `config/application.rb` |
| `[fizzy] saas/lib/fizzy/saas/hotcell_pdf_previewer.rb` | `lib/fastretro/hotcell_pdf_previewer.rb`, required from `config/initializers/hotcell.rb` |
| `[fizzy] saas/lib/fizzy/saas/unprocessable_attachments.rb`, `engine.rb` | `lib/fastretro/unprocessable_attachments.rb`, `config/initializers/hotcell.rb` |

The updated tests follow [fizzy] `saas/test/integration/unprocessable_representation_test.rb`,
`saas/test/models/unprocessable_attachment_test.rb`, `saas/test/lib/cell_test.rb` and
`saas/test/integration/hotcellz_test.rb`. They cover the corresponding controller,
upload lifecycle, configuration and diagnostic contracts in `test/integration/`,
`test/models/`, `test/lib/fastretro/` and `test/controllers/`. The existing
`test/integration/active_storage_authorization_test.rb` also runs with a real cell.

`hotcell/bin/development-root` supplies private short socket paths on macOS;
`hotcell/bin/test` and `hotcell/test/processing_test.rb` exercise the real client/server
transport, supplementing the Fizzy-derived tests.
