<?php

namespace Zackaj\LaravelDebounce\Commands\Concerns;

use ReflectionClass;
use Symfony\Component\Console\Attribute\AsCommand;

trait UsesAsCommandName
{
    /** Laravel 13.24+ parents name the command from their $signature, so re-apply the #[AsCommand] name. */
    protected function configure(): void
    {
        parent::configure();

        $attribute = (new ReflectionClass(static::class))->getAttributes(AsCommand::class)[0] ?? null;

        if ($attribute) {
            $this->setName($attribute->newInstance()->name);
        }
    }
}
