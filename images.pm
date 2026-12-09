#!/usr/bin/env perl

package images;

use Coro::LWP;
use Cpanel::JSON::XS qw(decode_json);
use common::sense;
use HTML::Entities;
use http;

our $debug = 0;

sub search {
	my ($self,$q) = @_;
	my @tab = ();

	for (my $n=0; $n<length($q); $n++) {
		if (ord(substr($q,$n,1)) < 64) {
			$q = substr($q,0,$n)."%".sprintf("%02x",ord(substr($q,$n,1))).substr($q,$n+1);
			$n += 2;
		}
	}
	say "images: q=$q";

	my $c = http::myget("https://www.bing.com/images/async?q=$q");
	foreach (split /\n/,$c) {
		my %args;
		if (/ m="({.+?)"/) {
			my $j = decode_entities($1);
			my ($w) = /expw=(\d+)/;
			my ($h) = /exph=(\d+)/;
			my $json = decode_json($j);
			# tbnid est un identifiant pour l'image, réutilisé pour un nom unique pour le fichier de cache
			($args{imgurl},$args{w},$args{h},$args{tbnid}) = ($json->{murl},$w,$h,$json->{mid});
			push @tab,\%args; # on garde tout, pourquoi se priver ?!!!
		}
	}
	$self->{tab} = \@tab;
}

sub new {
	my $self  = shift;
	my $class = ref($self) || $self;
	return bless {
	 tab => (),
	}, $class;
}

1;
