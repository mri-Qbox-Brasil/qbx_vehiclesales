local locale = GetConvar('ox:locale', 'pt-br'):lower()
return lib.loadJson(('mri.locales.%s'):format(locale == 'pt-br' and 'pt-br' or 'en')).game
