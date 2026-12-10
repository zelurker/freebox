package search;

use common::sense;
use WWW::Mechanize;
use HTTP::Cookies;
use HTML::Entities;
use MIME::Base64 qw(decode_base64url);

sub init {
	my $cookie_jar = HTTP::Cookies->new(
           file => "$ENV{'HOME'}/lwp_cookies.dat",
           autosave => 1,
         );
	my $mech = WWW::Mechanize->new(cookie_jar => $cookie_jar);
	# $mech->agent_alias("Linux Mozilla");

	#	$mech->agent("Mozilla/5.0 (X11; Linux x86_64; rv:152.0) Gecko/20100101 Firefox/152.0");
	$mech->timeout(12);
	$mech->default_header('Accept-Encoding' => scalar HTTP::Message::decodable());
	$mech;
}

sub search {
	my $q = shift;

	my $mech = init();
	$q =~ s/ /\+/g;
	eval {
		$mech->get("https://bing.com/search?q=$q&qs=n&form=QBRE&sp=-1&ghc=1&lq=0&pq=$q&sc=10-14&sk=");
	};
	local $_ = $mech->content();
	# cette syntaxe originale pour la regex est proposée par l'ia de google, voilà ses commentaires :
	# (j'adore l'idée d'utiliser { comme séparateur pour afficher la partie évaluée comme du code
	# normal !)
	# Ancrage sur ?. [^"?]+\? évite qu'un href sans query string ne fasse déborder le match jusqu'au
	# lien suivant sur la même ligne.
	# &amp; géré. Dans le HTML brut, &u= est souvent &amp;u=, et &amp; après u= laissait sinon amp;
	# collé à la fin du Base64 — ce qui fait foirer decode_base64url silencieusement ou ajoute des
	# octets bizarres.
	s{href="[^"?]+\?[^"]*?(?:&amp;|&)u=a1([^&"]+)(?:&amp;|&|")[^"]*"}{
		my $url = decode_base64url($1);
		'href="' . encode_entities($url, '"&<>') . '"'
	}ge;
	$mech->update_html($_);

	return $mech;
}

sub search_yahoo {
	my $q = shift;

	my $mech = init();
	eval {
		$mech->get("https://fr.search.yahoo.com/search");
		$mech->submit_form(
			form_number => 1,
			fields      => {
				"p" => $q,
				"fr" => "yfp-search-sb"
			}
		);
	};
	my $html = $mech->content;
	$html =~ s/href="https?:\/\/f?r.search.yahoo.com.+?RU=(.+?)\/.+?"/href="$1"/g;
	$html =~ s/%(..)/chr(hex($1))/ge;
	$mech->update_html($html);

	return $mech;
}

1;
