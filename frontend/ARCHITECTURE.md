# Architecture: Website

The infrastructure that serves https://www.lnybro.dk and routes traffic to it. The resources live in [infrastructure/website.tf](../infrastructure/website.tf); this folder holds the React single-page app they serve. The CI/CD pipeline that builds and deploys it is described in [ARCHITECTURE.md](../ARCHITECTURE.md) at the repository root.

## Request path

How a visitor's request reaches the site. Everything runs in Scaleway region `nl-ams` (Amsterdam).

```mermaid
flowchart LR
    user([Visitor's browser])

    subgraph registrar["DNS at the registrar (dnsplatform.dk)"]
        www["www.lnybro.dk<br/>CNAME → Edge Services endpoint"]
        apex["lnybro.dk<br/>(no record, unused)"]
    end

    subgraph edge["Scaleway Edge Services pipeline: lnybro-website"]
        direction LR
        dns["DNS stage<br/>(head stage)<br/>fqdns: www.lnybro.dk"]
        tls["TLS stage<br/>managed certificate"]
        cache["Cache stage<br/>fallback TTL 3600 s"]
        backend["Backend stage<br/>S3 website backend"]
        dns --> tls --> cache --> backend
    end

    subgraph storage["Scaleway Object Storage (nl-ams)"]
        bucket[("Website bucket<br/>public-read policy<br/>index + error doc: index.html")]
    end

    user -- "1. resolve" --> www
    user -- "2. HTTPS" --> dns
    backend -- "3. cache miss" --> bucket

    classDef muted fill:#f4f4f4,stroke:#bbb,color:#888,stroke-dasharray: 4 3
    class apex muted
```

- DNS records are kept at the registrar by hand; they are not managed by OpenTofu.
- There is no WAF or route stage: WAF is a paid add-on on the starter plan.
- The bucket's error document is `index.html`, so deep links such as `/projects/scaleway` load the React app, which then routes on the client side.

## Resources in website.tf

The OpenTofu resources that make up the website and how they reference each other. Arrows point from a resource to the resource it depends on.

```mermaid
flowchart LR
    subgraph bucketgrp["Website bucket"]
        b["scaleway_object_bucket.website"]
        bp["scaleway_object_bucket_policy.website<br/>s3:GetObject for everyone"]
        bw["scaleway_object_bucket_website_configuration.website"]
        bp --> b
        bw --> b
    end

    subgraph es["Edge Services (enable_edge_services)"]
        pl["scaleway_edge_services_pipeline.website"]
        be["…_backend_stage.website"]
        ca["…_cache_stage.website"]
        tl["…_tls_stage.website"]
        dn["…_dns_stage.website<br/>(enable_edge_dns_stage)"]
        hd["…_head_stage.website"]
        be --> pl
        ca --> be
        tl --> ca
        dn --> tl
        hd -->|"head = DNS stage<br/>(TLS stage if DNS disabled)"| dn
    end

    be -->|bucket_name| b

    out[/"Outputs: website_bucket_name · website_endpoint<br/>website_https_url · edge_services_default_fqdn"/]
    b -.-> out
    bw -.-> out
    dn -.-> out
```

- The pipeline, DNS stage and head stage must be created in the same apply. A pipeline created without a DNS stage could not have one added later.
