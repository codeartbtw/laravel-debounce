<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Artisan;
use Zackaj\LaravelDebounce\DebounceServiceProvider;
use Zackaj\LaravelDebounce\Tests\BaseCase;

class MakeCommandsTest extends BaseCase
{
    protected function getPackageProviders($app)
    {
        return [DebounceServiceProvider::class];
    }

    public function test_artisan_list_runs_with_make_commands_registered()
    {
        $this->artisan('list')->assertSuccessful();
    }

    public function test_make_commands_are_registered_under_their_own_names()
    {
        $commands = Artisan::all();

        foreach (['make:debounce-job', 'make:debounce-command', 'make:debounce-notification'] as $name) {
            $this->assertArrayHasKey($name, $commands);
            $this->assertSame($name, $commands[$name]->getName());
        }
    }

    public function test_make_commands_keep_parent_arguments_and_options()
    {
        $definition = Artisan::all()['make:debounce-job']->getDefinition();

        $this->assertTrue($definition->hasArgument('name'));
        $this->assertTrue($definition->hasOption('sync'));
        $this->assertTrue($definition->hasOption('force'));
    }
}
