<?php

namespace Zackaj\LaravelDebounce\Commands;

use Illuminate\Foundation\Console\ConsoleMakeCommand;
use Symfony\Component\Console\Attribute\AsCommand;
use Zackaj\LaravelDebounce\Commands\Concerns\UsesAsCommandName;

#[AsCommand(name: 'make:debounce-command')]
class DebounceConsoleMakeCommand extends ConsoleMakeCommand
{
    use UsesAsCommandName;

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Create a new Artisan debounce command';

    /**
     * Get the stub file for the generator.
     *
     * @return string
     */
    protected function getStub()
    {
        $relativePath = '/stubs/debounceConsole.stub';

        return __DIR__.$relativePath;
    }
}
