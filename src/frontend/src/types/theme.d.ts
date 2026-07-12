import { PaletteOptions, Palette, TypographyVariantsOptions, TypographyVariants } from '@mui/material/styles';

declare module '@mui/material/styles' {
  interface TypeBackground {
    sidebar?: string;
    topmenu?: string;

  }

  interface Palette {
    background: TypeBackground;
  }

  interface PaletteOptions {
    background?: Partial<TypeBackground>;
  }

  interface TypographyVariants {
    title: React.CSSProperties;
  }


  interface TypographyVariantsOptions {
    title?: React.CSSProperties;
  }

}

declare module '@mui/material/Typography' {
  interface TypographyPropsVariantOverrides {
    title: true;
  }
}