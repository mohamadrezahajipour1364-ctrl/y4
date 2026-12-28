Bank logo assets are loaded offline from assets/banks/<bank-id>.png.
Supported ids are listed in lib/banks.dart.

The supplied CardYar 1.3.0 archive did not include bank logo image files. The app
therefore displays a clearly text-based bank mark until an image is supplied; it
does not pretend that the text fallback is an official logo.

A public collection of Iranian bank logos that states free commercial and
non-commercial use is available at:
https://github.com/amastaneh/IranianBankLogos

Before adding any image, match it to the correct bank and save it using the
exact bank id from lib/banks.dart, for example mellat.png or melli.png.
