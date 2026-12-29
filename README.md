# Fast Retro

Fast Retro helps teams run [retrospectives](https://www.scrum.org/resources/what-is-a-sprint-retrospective) together in real time.
The hosted service has closed. Fast Retro is available for self-hosting with no usage limits or subscription.

## Running your own Fast Retro instance

If you want to run your own Fast Retro instance, you can use Docker or deploy with Kamal.

### Docker

We provide pre-built Docker images at `ghcr.io/jangocg/fastretro`. See the [Docker deployment guide](docs/docker-deployment.md) for detailed instructions.

### Kamal

For more flexibility to customize your Fast Retro installation and deploy changes to your server, we recommend deploying with [Kamal](https://kamal-deploy.org/). See the [Kamal deployment guide](docs/kamal-deployment.md) for step-by-step instructions.


## Development

Please see our [Development guide](docs/development.md) for how to get Fast Retro set up for local development.

Rails 8.2 is pinned from the Rails development branch. Image processing runs locally by default.
See the [Hotcell guide](docs/hotcell.md) for optional isolation.


## Contributing

We welcome contributions!


## License

Fast Retro is released under the [O'Saasy License](LICENSE.md).

